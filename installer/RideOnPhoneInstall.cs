// TWIND · RideOnPhoneInstall
// Small Windows helper that installs twind.apk on an Android phone connected
// over USB using the bundled Android SDK Platform-Tools (adb).
//
// Built with the .NET Framework 4.x C# compiler (csc.exe), so it uses C# 5
// syntax only. No network access, no telemetry, no admin rights required.

using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Drawing;
using System.IO;
using System.Text;
using System.Threading;
using System.Windows.Forms;

namespace RideOn.Installer
{
    internal sealed class AndroidDevice
    {
        public string Serial;
        public string State;
        public string Model;

        public string DisplayName
        {
            get
            {
                if (!string.IsNullOrEmpty(Model)) return Model + " (" + Serial + ")";
                return Serial;
            }
        }
    }

    internal static class InstallerCore
    {
        public const string AppId = "app.rideon.mobile";

        public static string BaseDir
        {
            get { return AppDomain.CurrentDomain.BaseDirectory; }
        }

        public static string AdbPath
        {
            get
            {
                string bundled = Path.Combine(BaseDir, "adb.exe");
                if (File.Exists(bundled)) return bundled;
                return "adb";
            }
        }

        public static string ApkPath
        {
            get
            {
                string direct = Path.Combine(BaseDir, "twind.apk");
                if (File.Exists(direct)) return direct;
                string alt = Path.Combine(BaseDir, "twind-v0.1.0+10-release.apk");
                if (File.Exists(alt)) return alt;
                return direct;
            }
        }

        /// <summary>Runs adb and returns combined stdout/stderr (UTF-8).</summary>
        public static string RunAdb(string arguments, int timeoutMs, out int exitCode)
        {
            StringBuilder output = new StringBuilder();
            exitCode = -1;
            try
            {
                ProcessStartInfo psi = new ProcessStartInfo(AdbPath, arguments);
                psi.UseShellExecute = false;
                psi.RedirectStandardOutput = true;
                psi.RedirectStandardError = true;
                psi.CreateNoWindow = true;
                psi.StandardOutputEncoding = Encoding.UTF8;
                psi.StandardErrorEncoding = Encoding.UTF8;
                using (Process p = new Process())
                {
                    p.StartInfo = psi;
                    p.OutputDataReceived += delegate(object s, DataReceivedEventArgs e)
                    {
                        if (e.Data != null) { lock (output) { output.AppendLine(e.Data); } }
                    };
                    p.ErrorDataReceived += delegate(object s, DataReceivedEventArgs e)
                    {
                        if (e.Data != null) { lock (output) { output.AppendLine(e.Data); } }
                    };
                    p.Start();
                    p.BeginOutputReadLine();
                    p.BeginErrorReadLine();
                    if (!p.WaitForExit(timeoutMs))
                    {
                        try { p.Kill(); } catch { }
                        lock (output) { output.AppendLine("Превышено время ожидания adb."); }
                        return output.ToString();
                    }
                    p.WaitForExit();
                    exitCode = p.ExitCode;
                }
            }
            catch (Exception ex)
            {
                lock (output) { output.AppendLine("Не удалось запустить adb: " + ex.Message); }
                return output.ToString();
            }
            lock (output) { return output.ToString(); }
        }

        public static List<AndroidDevice> ListDevices(out string error)
        {
            error = null;
            int code;
            string raw = RunAdb("devices -l", 20000, out code);
            List<AndroidDevice> list = new List<AndroidDevice>();
            if (code != 0)
            {
                error = raw.Trim();
                return list;
            }
            string[] lines = raw.Replace("\r", "").Split('\n');
            foreach (string line in lines)
            {
                string t = line.Trim();
                if (t.Length == 0 || t.StartsWith("List of devices") || t.StartsWith("*"))
                    continue;
                string[] parts = t.Split(new char[] { ' ', '\t' }, StringSplitOptions.RemoveEmptyEntries);
                if (parts.Length < 2) continue;
                string state = parts[1];
                if (state != "device" && state != "unauthorized" && state != "offline" &&
                    state != "authorizing" && state != "recovery" && state != "sideload")
                    continue;
                AndroidDevice d = new AndroidDevice();
                d.Serial = parts[0];
                d.State = state;
                for (int i = 2; i < parts.Length; i++)
                {
                    if (parts[i].StartsWith("model:"))
                        d.Model = parts[i].Substring(6).Replace('_', ' ');
                }
                list.Add(d);
            }
            return list;
        }

        public static void StopAdbServer()
        {
            int code;
            RunAdb("kill-server", 4000, out code);
        }

        /// <summary>Installs the APK on one authorized device. Returns true on success.</summary>
        public static bool InstallOnDevice(AndroidDevice device, Action<string> log)
        {
            string apk = ApkPath;
            if (!File.Exists(apk))
            {
                log("Файл twind.apk не найден рядом с установщиком.");
                return false;
            }
            log("Установка на " + device.DisplayName + "…");
            int code;
            string output = RunAdb(
                "-s " + device.Serial + " install -r \"" + apk + "\"",
                300000,
                out code);
            foreach (string line in output.Replace("\r", "").Split('\n'))
            {
                string s = line.Trim();
                if (s.Length > 0) log("  " + s);
            }
            bool ok = code == 0;
            if (ok)
            {
                log("Готово: TWIND установлен на " + device.DisplayName + ".");
                // Best effort: open the app on the phone right after install.
                int launchCode;
                RunAdb(
                    "-s " + device.Serial +
                    " shell monkey -p " + AppId + " -c android.intent.category.LAUNCHER 1",
                    15000,
                    out launchCode);
            }
            else
            {
                log("Установка на " + device.DisplayName + " не удалась.");
                log(HintForFailure(output));
            }
            return ok;
        }

        public static string HintForFailure(string output)
        {
            string o = output ?? "";
            if (o.IndexOf("INSTALL_FAILED_UPDATE_INCOMPATIBLE", StringComparison.OrdinalIgnoreCase) >= 0 ||
                o.IndexOf("signatures do not match", StringComparison.OrdinalIgnoreCase) >= 0)
                return "Подсказка: на телефоне уже установлена TWIND с другой подписью. Удалите старую версию TWIND на телефоне и повторите.";
            if (o.IndexOf("INSTALL_FAILED_USER_RESTRICTED", StringComparison.OrdinalIgnoreCase) >= 0)
                return "Подсказка: включите на телефоне в «Для разработчиков» пункт «Установка через USB» (или «Отладка по USB (Настройки безопасности)») и повторите.";
            if (o.IndexOf("INSTALL_FAILED_INSUFFICIENT_STORAGE", StringComparison.OrdinalIgnoreCase) >= 0)
                return "Подсказка: на телефоне не хватает места. Освободите память и повторите.";
            if (o.IndexOf("no devices", StringComparison.OrdinalIgnoreCase) >= 0 ||
                o.IndexOf("device not found", StringComparison.OrdinalIgnoreCase) >= 0 ||
                o.IndexOf("device offline", StringComparison.OrdinalIgnoreCase) >= 0)
                return "Подсказка: телефон отключился. Переподключите кабель и нажмите «Проверить».";
            if (o.IndexOf("unauthorized", StringComparison.OrdinalIgnoreCase) >= 0)
                return "Подсказка: подтвердите на телефоне запрос «Разрешить отладку по USB» и повторите.";
            return "Подсказка: проверьте кабель и разрешение «Отладка по USB». Можно сохранить APK на рабочий стол и установить его на телефоне вручную.";
        }

        public static bool IsSuccessOutput(string output)
        {
            if (output == null) return false;
            return output.IndexOf("Success", StringComparison.OrdinalIgnoreCase) >= 0;
        }
    }

    internal sealed class MainForm : Form
    {
        private static readonly Color Bg = Color.FromArgb(0x0B, 0x0C, 0x10);
        private static readonly Color Card = Color.FromArgb(0x17, 0x19, 0x1F);
        private static readonly Color CardHi = Color.FromArgb(0x1E, 0x21, 0x29);
        private static readonly Color Stroke = Color.FromArgb(0x3A, 0x3F, 0x4B);
        private static readonly Color Orange = Color.FromArgb(0xFF, 0x5B, 0x20);
        private static readonly Color OrangeDim = Color.FromArgb(0x4A, 0x2C, 0x1E);
        private static readonly Color TextMain = Color.FromArgb(0xF5, 0xF6, 0xF8);
        private static readonly Color TextDim = Color.FromArgb(0x9A, 0xA0, 0xAE);
        private static readonly Color TextFaint = Color.FromArgb(0x6B, 0x71, 0x80);
        private static readonly Color Green = Color.FromArgb(0x49, 0xE5, 0xA5);
        private static readonly Color Warning = Color.FromArgb(0xFF, 0xC2, 0x4B);

        private Label _lblStatus;
        private Button _btnInstall;
        private Button _btnCopy;
        private Button _btnHelp;
        private Button _btnRefresh;
        private TextBox _txtLog;
        private System.Windows.Forms.Timer _timer;

        private volatile bool _busy;
        private volatile bool _checking;
        private bool _adbTouched;
        private List<AndroidDevice> _devices = new List<AndroidDevice>();

        public MainForm()
        {
            Text = "TWIND — установка на телефон";
            ClientSize = new Size(560, 508);
            FormBorderStyle = FormBorderStyle.FixedSingle;
            MaximizeBox = false;
            StartPosition = FormStartPosition.CenterScreen;
            BackColor = Bg;
            ForeColor = TextMain;
            Font = new Font("Segoe UI", 10f, FontStyle.Regular);
            try { Icon = Icon.ExtractAssociatedIcon(Application.ExecutablePath); } catch { }

            Label logo = new Label();
            logo.Text = "TWIND";
            logo.Font = new Font("Segoe UI", 28f, FontStyle.Bold);
            logo.ForeColor = TextMain;
            logo.AutoSize = true;
            logo.Location = new Point(24, 14);
            Controls.Add(logo);

            Label tagline = new Label();
            tagline.Text = "Больше, чем дорога.";
            tagline.Font = new Font("Segoe UI", 10.5f, FontStyle.Regular);
            tagline.ForeColor = Orange;
            tagline.AutoSize = true;
            tagline.Location = new Point(29, 68);
            Controls.Add(tagline);

            Label subtitle = new Label();
            subtitle.Text = "Установка приложения на Android-телефон";
            subtitle.Font = new Font("Segoe UI", 11.5f, FontStyle.Bold);
            subtitle.ForeColor = TextMain;
            subtitle.AutoSize = true;
            subtitle.Location = new Point(27, 106);
            Controls.Add(subtitle);

            _btnRefresh = MakeGhostButton("Проверить", new Rectangle(410, 102, 122, 32), 9.5f);
            _btnRefresh.Click += delegate { CheckDevices(); };
            Controls.Add(_btnRefresh);

            _lblStatus = new Label();
            _lblStatus.Location = new Point(27, 146);
            _lblStatus.Size = new Size(506, 48);
            _lblStatus.Font = new Font("Segoe UI", 10f, FontStyle.Regular);
            _lblStatus.ForeColor = TextDim;
            _lblStatus.Text = "Ищу подключённый телефон…";
            Controls.Add(_lblStatus);

            _btnInstall = new Button();
            _btnInstall.Text = "УСТАНОВИТЬ НА ТЕЛЕФОН";
            _btnInstall.Font = new Font("Segoe UI", 11.5f, FontStyle.Bold);
            _btnInstall.FlatStyle = FlatStyle.Flat;
            _btnInstall.FlatAppearance.BorderSize = 0;
            _btnInstall.BackColor = OrangeDim;
            _btnInstall.ForeColor = TextDim;
            _btnInstall.Location = new Point(27, 200);
            _btnInstall.Size = new Size(506, 52);
            _btnInstall.Enabled = false;
            _btnInstall.Cursor = Cursors.Hand;
            _btnInstall.Click += delegate { StartInstall(); };
            Controls.Add(_btnInstall);

            _btnCopy = MakeGhostButton("Сохранить APK на рабочий стол", new Rectangle(27, 264, 248, 44), 9.5f);
            _btnCopy.Click += delegate { CopyApkToDesktop(); };
            Controls.Add(_btnCopy);

            _btnHelp = MakeGhostButton("Как включить отладку по USB?", new Rectangle(285, 264, 248, 44), 9.5f);
            _btnHelp.Click += delegate { ShowHelp(); };
            Controls.Add(_btnHelp);

            Label logTitle = new Label();
            logTitle.Text = "ЖУРНАЛ";
            logTitle.Font = new Font("Segoe UI", 8f, FontStyle.Bold);
            logTitle.ForeColor = TextFaint;
            logTitle.AutoSize = true;
            logTitle.Location = new Point(28, 322);
            Controls.Add(logTitle);

            _txtLog = new TextBox();
            _txtLog.Multiline = true;
            _txtLog.ReadOnly = true;
            _txtLog.BorderStyle = BorderStyle.None;
            _txtLog.BackColor = Card;
            _txtLog.ForeColor = TextDim;
            _txtLog.Font = new Font("Consolas", 8.5f, FontStyle.Regular);
            _txtLog.Location = new Point(27, 344);
            _txtLog.Size = new Size(506, 88);
            _txtLog.ScrollBars = ScrollBars.Vertical;
            Controls.Add(_txtLog);

            Label footer = new Label();
            footer.Text = "Телефон подключается по USB-кабелю. Если установить по USB не получается, сохраните APK на рабочий стол, перешлите файл на телефон и откройте его там. TWIND не является экстренной службой.";
            footer.Font = new Font("Segoe UI", 8.5f, FontStyle.Regular);
            footer.ForeColor = TextFaint;
            footer.Location = new Point(27, 444);
            footer.Size = new Size(506, 52);
            footer.AutoEllipsis = true;
            Controls.Add(footer);

            _timer = new System.Windows.Forms.Timer();
            _timer.Interval = 2500;
            _timer.Tick += delegate
            {
                if (!_busy && !_checking) CheckDevices();
            };

            Shown += delegate
            {
                _timer.Start();
                CheckDevices();
            };
            FormClosing += delegate
            {
                _timer.Stop();
                if (_adbTouched)
                {
                    try { InstallerCore.StopAdbServer(); } catch { }
                }
            };
        }

        private Button MakeGhostButton(string text, Rectangle bounds, float fontSize)
        {
            Button b = new Button();
            b.Text = text;
            b.Font = new Font("Segoe UI", fontSize, FontStyle.Bold);
            b.FlatStyle = FlatStyle.Flat;
            b.FlatAppearance.BorderSize = 1;
            b.FlatAppearance.BorderColor = Stroke;
            b.FlatAppearance.MouseOverBackColor = Stroke;
            b.BackColor = CardHi;
            b.ForeColor = TextMain;
            b.Location = bounds.Location;
            b.Size = bounds.Size;
            b.Cursor = Cursors.Hand;
            return b;
        }

        private void AppendLog(string line)
        {
            if (InvokeRequired)
            {
                try { BeginInvoke(new Action<string>(AppendLog), line); } catch { }
                return;
            }
            _txtLog.AppendText(line + Environment.NewLine);
        }

        private void SetStatus(string text, Color color)
        {
            if (InvokeRequired)
            {
                try { BeginInvoke(new Action<string, Color>(SetStatus), text, color); } catch { }
                return;
            }
            _lblStatus.Text = text;
            _lblStatus.ForeColor = color;
        }

        private void SetInstallEnabled(bool enabled)
        {
            if (InvokeRequired)
            {
                try { BeginInvoke(new Action<bool>(SetInstallEnabled), enabled); } catch { }
                return;
            }
            _btnInstall.Enabled = enabled;
            _btnInstall.BackColor = enabled ? Orange : OrangeDim;
            _btnInstall.ForeColor = enabled ? Color.White : TextDim;
        }

        private void CheckDevices()
        {
            if (_checking || _busy) return;
            _checking = true;
            _adbTouched = true;
            ThreadPool.QueueUserWorkItem(delegate
            {
                string error;
                List<AndroidDevice> list = InstallerCore.ListDevices(out error);
                _devices = list;
                ApplyDevices(list, error);
                _checking = false;
            });
        }

        private void ApplyDevices(List<AndroidDevice> list, string error)
        {
            if (error != null)
            {
                SetStatus("Не удалось запустить adb. Сохраните APK на рабочий стол и установите его на телефоне вручную.", Warning);
                SetInstallEnabled(false);
                return;
            }
            List<AndroidDevice> ready = new List<AndroidDevice>();
            List<AndroidDevice> unauthorized = new List<AndroidDevice>();
            foreach (AndroidDevice d in list)
            {
                if (d.State == "device") ready.Add(d);
                else if (d.State == "unauthorized" || d.State == "authorizing") unauthorized.Add(d);
            }
            if (ready.Count > 0)
            {
                StringBuilder names = new StringBuilder();
                foreach (AndroidDevice d in ready)
                {
                    if (names.Length > 0) names.Append(", ");
                    names.Append(d.DisplayName);
                }
                string suffix = ready.Count == 1 ? "" : " (устройств: " + ready.Count + ")";
                SetStatus("Телефон найден: " + names + suffix + ". Можно устанавливать.", Green);
                SetInstallEnabled(true);
            }
            else if (unauthorized.Count > 0)
            {
                SetStatus("Телефон подключён, но доступ не подтверждён. Разблокируйте телефон и нажмите «Разрешить отладку по USB».", Warning);
                SetInstallEnabled(false);
            }
            else
            {
                SetStatus("Телефон не найден. Подключите Android-телефон по USB-кабелю и включите «Отладка по USB».", TextDim);
                SetInstallEnabled(false);
            }
        }

        private void StartInstall()
        {
            List<AndroidDevice> ready = new List<AndroidDevice>();
            foreach (AndroidDevice d in _devices)
                if (d.State == "device") ready.Add(d);
            if (ready.Count == 0)
            {
                MessageBox.Show(this,
                    "Подключённый телефон не найден. Подключите телефон по USB и подтвердите отладку на телефоне.",
                    "TWIND", MessageBoxButtons.OK, MessageBoxIcon.Information);
                return;
            }
            if (!File.Exists(InstallerCore.ApkPath))
            {
                MessageBox.Show(this, "twind.apk не найден. Переустановите установщик TWIND.", "TWIND",
                    MessageBoxButtons.OK, MessageBoxIcon.Error);
                return;
            }
            _busy = true;
            _btnInstall.Enabled = false;
            _btnInstall.BackColor = OrangeDim;
            _btnInstall.ForeColor = TextDim;
            _btnRefresh.Enabled = false;
            _btnCopy.Enabled = false;
            _btnHelp.Enabled = false;
            _txtLog.Clear();
            AppendLog("Проверяю телефон…");

            ThreadPool.QueueUserWorkItem(delegate
            {
                int success = 0;
                int failed = 0;
                StringBuilder details = new StringBuilder();
                foreach (AndroidDevice d in ready)
                {
                    string lastError = null;
                    bool ok = InstallerCore.InstallOnDevice(d, delegate(string line)
                    {
                        AppendLog(line);
                        if (line.IndexOf("INSTALL_FAILED", StringComparison.OrdinalIgnoreCase) >= 0 ||
                            line.IndexOf("Failure", StringComparison.OrdinalIgnoreCase) >= 0 ||
                            line.IndexOf("Подсказка:", StringComparison.OrdinalIgnoreCase) >= 0)
                            lastError = line;
                    });
                    if (ok) success++;
                    else
                    {
                        failed++;
                        if (details.Length > 0) details.AppendLine();
                        details.Append(d.DisplayName + ": " + (lastError ?? "см. журнал"));
                    }
                }
                FinishInstall(success, failed, details.ToString());
            });
        }

        private void FinishInstall(int success, int failed, string details)
        {
            _busy = false;
            if (InvokeRequired)
            {
                try { BeginInvoke(new Action<int, int, string>(FinishInstall), success, failed, details); } catch { }
                return;
            }
            _btnRefresh.Enabled = true;
            _btnCopy.Enabled = true;
            _btnHelp.Enabled = true;
            CheckDevices();
            if (failed == 0 && success > 0)
            {
                MessageBox.Show(this,
                    "TWIND установлен! Приложение уже открывается на телефоне.\n\nИконка TWIND появится в списке приложений телефона.",
                    "Готово", MessageBoxButtons.OK, MessageBoxIcon.Information);
            }
            else if (success > 0 && failed > 0)
            {
                MessageBox.Show(this,
                    "Установлено на " + success + " из " + (success + failed) + " устройств.\n\n" + details,
                    "TWIND", MessageBoxButtons.OK, MessageBoxIcon.Warning);
            }
            else
            {
                MessageBox.Show(this,
                    "Не удалось установить приложение.\n\n" + details + "\n\nМожно нажать «Сохранить APK на рабочий стол» и установить файл на телефоне вручную.",
                    "TWIND", MessageBoxButtons.OK, MessageBoxIcon.Warning);
            }
        }

        private void CopyApkToDesktop()
        {
            try
            {
                string apk = InstallerCore.ApkPath;
                if (!File.Exists(apk))
                {
                    MessageBox.Show(this, "twind.apk не найден. Переустановите установщик TWIND.", "TWIND",
                        MessageBoxButtons.OK, MessageBoxIcon.Error);
                    return;
                }
                string desktop = Environment.GetFolderPath(Environment.SpecialFolder.DesktopDirectory);
                string destApk = Path.Combine(desktop, "TWIND-0.1.0.apk");
                string destTxt = Path.Combine(desktop, "TWIND — как установить.txt");
                File.Copy(apk, destApk, true);
                string memo =
                    "TWIND 0.1.0 — установка на телефон без компьютера\r\n" +
                    "=====================================================\r\n\r\n" +
                    "1. Передайте файл TWIND-0.1.0.apk на телефон любым способом:\r\n" +
                    "   кабелем, через облако, Telegram («Избранное») или почтой.\r\n" +
                    "2. Откройте файл на телефоне (проводник → Загрузки).\r\n" +
                    "3. Если телефон спросит разрешение, разрешите установку из этого источника.\r\n" +
                    "4. Нажмите «Установить».\r\n" +
                    "5. Запустите TWIND и выберите «Попробовать без регистрации».\r\n\r\n" +
                    "Установка по USB из программы-установщика на компьютере:\r\n" +
                    "включите на телефоне «Для разработчиков → Отладка по USB»,\r\n" +
                    "подключите кабель и нажмите «Установить на телефон».\r\n\r\n" +
                    "TWIND не является экстренной службой и не заменяет звонок в 112.\r\n";
                File.WriteAllText(destTxt, memo, new UTF8Encoding(false));
                AppendLog("APK сохранён: " + destApk);
                DialogResult open = MessageBox.Show(this,
                    "Файл сохранён на рабочий стол:\n" + destApk + "\n\nОткрыть папку с файлом?",
                    "TWIND", MessageBoxButtons.YesNo, MessageBoxIcon.Information);
                if (open == DialogResult.Yes)
                {
                    try
                    {
                        Process.Start("explorer.exe", "/select,\"" + destApk + "\"");
                    }
                    catch { }
                }
            }
            catch (Exception ex)
            {
                MessageBox.Show(this, "Не удалось сохранить APK: " + ex.Message, "TWIND",
                    MessageBoxButtons.OK, MessageBoxIcon.Error);
            }
        }

        private void ShowHelp()
        {
            string text =
                "Как включить отладку по USB на Android:\r\n\r\n" +
                "1. Настройки → О телефоне → 7 раз нажмите «Номер сборки».\r\n" +
                "2. Настройки → Для разработчиков → включите «Отладка по USB».\r\n" +
                "   На некоторых телефонах также включите «Установка через USB».\r\n" +
                "3. Подключите телефон к компьютеру USB-кабелем (кабель должен передавать данные).\r\n" +
                "4. На экране телефона появится запрос «Разрешить отладку по USB?» — нажмите «Разрешить».\r\n" +
                "5. Нажмите «Проверить», затем «Установить на телефон».\r\n\r\n" +
                "Если USB не подходит: нажмите «Сохранить APK на рабочий стол», перешлите файл TWIND-0.1.0.apk на телефон и откройте его там.";
            MessageBox.Show(this, text, "TWIND — справка", MessageBoxButtons.OK, MessageBoxIcon.Information);
        }
    }

    internal static class Program
    {
        [STAThread]
        private static void Main(string[] args)
        {
            Application.EnableVisualStyles();
            Application.SetCompatibleTextRenderingDefault(false);
            Application.Run(new MainForm());
        }
    }
}
