using System;
using System.Diagnostics;
using System.Drawing;
using System.IO;
using System.Reflection;
using System.Runtime.InteropServices;
using System.Windows.Forms;
using Microsoft.Web.WebView2.Core;
using Microsoft.Web.WebView2.WinForms;

namespace ShiGuangCiYu
{
    static class Program
    {
        internal static string BaseDir;
        internal static string WebDir;

        [DllImport("kernel32", SetLastError = true, CharSet = CharSet.Unicode)]
        static extern bool SetDllDirectory(string lpPathName);

        [STAThread]
        static void Main()
        {
            AppDomain.CurrentDomain.AssemblyResolve += (s, e) =>
            {
                string simple = new AssemblyName(e.Name).Name;
                if (simple == "Microsoft.Web.WebView2.Core" || simple == "Microsoft.Web.WebView2.WinForms")
                {
                    var asm = Assembly.GetExecutingAssembly();
                    using (var st = asm.GetManifestResourceStream(simple + ".dll"))
                    {
                        if (st == null) return null;
                        var buf = new byte[st.Length];
                        int read = 0;
                        while (read < buf.Length)
                        {
                            int n = st.Read(buf, read, buf.Length - read);
                            if (n <= 0) break;
                            read += n;
                        }
                        return Assembly.Load(buf);
                    }
                }
                return null;
            };

            BaseDir = Path.Combine(
                Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData),
                "ShiGuangCiYu");
            WebDir = Path.Combine(BaseDir, "web");
            try { Directory.CreateDirectory(WebDir); }
            catch { }

            // 解出页面与 WebView2 原生加载器（已存在则尽量覆盖，失败就沿用旧文件）
            Extract("app.html", Path.Combine(WebDir, "index.html"), true);
            Extract("WebView2Loader.dll", Path.Combine(BaseDir, "WebView2Loader.dll"), false);
            try { SetDllDirectory(BaseDir); }
            catch { }

            Application.EnableVisualStyles();
            Application.SetCompatibleTextRenderingDefault(false);
            Application.Run(new MainForm());
        }

        internal static void Extract(string resName, string dest, bool overwrite)
        {
            try
            {
                if (File.Exists(dest) && !overwrite) return;
                var asm = Assembly.GetExecutingAssembly();
                using (var s = asm.GetManifestResourceStream(resName))
                {
                    if (s == null) return;
                    string tmp = dest + ".tmp" + Guid.NewGuid().ToString("N").Substring(0, 8);
                    using (var fs = new FileStream(tmp, FileMode.Create, FileAccess.Write, FileShare.None))
                        s.CopyTo(fs);
                    try
                    {
                        if (File.Exists(dest)) File.Delete(dest);
                        File.Move(tmp, dest);
                    }
                    catch
                    {
                        try { File.Delete(tmp); } catch { }
                    }
                }
            }
            catch { }
        }
    }

    class MainForm : Form
    {
        WebView2 web;

        public MainForm()
        {
            Text = "拾光词屿 · WORDS & STARS";
            Width = 1380;
            Height = 920;
            MinimumSize = new Size(880, 600);
            StartPosition = FormStartPosition.CenterScreen;
            BackColor = Color.FromArgb(18, 18, 20);
            try { Icon = Icon.ExtractAssociatedIcon(Application.ExecutablePath); }
            catch { }

            web = new WebView2();
            web.Dock = DockStyle.Fill;
            Controls.Add(web);
            Load += async (s, e) => await InitAsync();
        }

        async System.Threading.Tasks.Task InitAsync()
        {
            try
            {
                var udf = Path.Combine(Program.BaseDir, "udf");
                var env = await CoreWebView2Environment.CreateAsync(null, udf);
                await web.EnsureCoreWebView2Async(env);
                var core = web.CoreWebView2;

                core.Settings.AreDevToolsEnabled = false;
                core.Settings.IsStatusBarEnabled = false;
                core.Settings.IsSwipeNavigationEnabled = false;
                core.Settings.AreBrowserAcceleratorKeysEnabled = true;

                core.SetVirtualHostNameToFolderMapping(
                    "shiguang.local", Program.WebDir, CoreWebView2HostResourceAccessKind.Allow);

                core.NewWindowRequested += (s, e) =>
                {
                    e.Handled = true;
                    try
                    {
                        if (e.Uri != null && e.Uri.StartsWith("http") && !e.Uri.Contains("shiguang.local"))
                            Process.Start(new ProcessStartInfo(e.Uri) { UseShellExecute = true });
                        else if (e.Uri != null)
                            core.Navigate(e.Uri);
                    }
                    catch { }
                };

                core.Navigate("https://shiguang.local/index.html");
            }
            catch (Exception ex)
            {
                MessageBox.Show(
                    "程序启动失败：\r\n\r\n" + ex.Message +
                    "\r\n\r\n请确认系统已安装 Microsoft Edge WebView2 运行时。",
                    "拾光词屿", MessageBoxButtons.OK, MessageBoxIcon.Error);
            }
        }
    }
}