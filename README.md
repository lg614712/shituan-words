# 拾光词屿 · WORDS &amp; STARS

把单页网页 `拾光词屿.html` 封装成 Windows 桌面程序的工程。双击 exe 得到的是一个独立应用窗口——没有地址栏、没有标签页、没有浏览器外壳，页面和依赖全部打进了一个文件。

> 剧情、文案与图片素材来自第三方粉丝二创作品，本仓库仅做本地封装，版权归原作者所有，仅供个人学习使用。

## 直接使用

下载 `拾光词屿.exe`，双击运行。不需要安装，不需要配套 DLL，可以放到任意目录。

系统要求：

- 64 位 Windows 10 / 11
- Microsoft Edge WebView2 运行时（Win10/11 一般自带；未安装时程序会弹窗提示，可从微软官网下载 Evergreen 运行时）

## 成品

| 文件 | 说明 |
| --- | --- |
| `拾光词屿.exe` | 单文件程序，约 7.7 MB，内嵌页面、WebView2 加载器与托管库 |
| `拾光词屿.html` | 原始单页网页（约 6.8 MB），可直接用浏览器打开 |
| `程序运行截图.png` | 程序窗口实际运行画面 |
| `src/Main.cs` | 宿主程序源码（C# / WinForms + WebView2） |
| `src/make_icon.ps1` | 图标生成脚本（System.Drawing 绘制，输出多尺寸 ICO） |
| `src/build.ps1` | 一键构建脚本，下载 SDK → 生成图标 → 编译 exe |

## 实现方式

- **宿主**：.NET Framework 4.x 的 WinForms 窗体承载 `WebView2` 控件，窗口尺寸 1380×920，居中启动，使用自定义图标。
- **页面加载**：页面不以 `file://` 打开，而是启动时解到 `%LOCALAPPDATA%\ShiGuangCiYu\web\index.html`，再用 `SetVirtualHostNameToFolderMapping` 映射到虚拟域名 `https://shiguang.local`。这样页面的 `localStorage`、Cookie 等按固定来源存取，重开程序数据不丢。
- **单文件**：HTML、`WebView2Loader.dll`、`Microsoft.Web.WebView2.Core.dll`、`Microsoft.Web.WebView2.WinForms.dll` 全部以 `/resource` 嵌入 exe；托管库通过 `AssemblyResolve` 从程序集资源直接加载，原生加载器解出到用户目录后由 `SetDllDirectory` 引导。
- **界面裁剪**：关闭开发者工具、状态栏、边缘滑动导航；`window.open` 指向外部的链接交给系统默认浏览器打开，站内跳转留在程序窗口内。

## 数据与卸载

运行时数据位于 `%LOCALAPPDATA%\ShiGuangCiYu\`：

- `web\`：解出的页面副本
- `udf\`：WebView2 用户数据目录（本地存储、缓存）
- `WebView2Loader.dll`：解出的原生加载器

删除程序后手动删掉该目录即可彻底清理。

## 重新构建

```powershell
cd src
.\build.ps1
```

脚本会从 nuget.org 取最新稳定版 WebView2 SDK，调用系统自带 `csc.exe` 编译，产物输出到项目根目录的 `拾光词屿.exe`。

修改页面内容后重新执行一次即可，无需改动 C# 代码。

## 已知限制

- 仅支持 x64 Windows，无 32 位版本。
- exe 内嵌的是构建当时的页面快照；页面更新后必须重新编译才会生效。
- 页面自身若依赖外网资源（字体、CDN），离线环境下部分样式会退化。