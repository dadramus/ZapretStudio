param(
    [string]$Zip,
    [string]$Stub,
    [string]$Icon,
    [string]$Dir,
    [switch]$Silent
)

# Окно установщика Zapret Studio: распаковка архива, ярлык, запуск.

$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.IO.Compression.FileSystem

$ExeName = 'Zapret Studio 2.7.1.exe'
$VerName = 'Zapret Studio 2.7.1'
$VerNum = '2.7.1'

# ------------------------------------------------------------------ распаковка
function Open-Pack {
    $z = [IO.Compression.ZipFile]::OpenRead($Zip)
    $list = New-Object System.Collections.ArrayList
    foreach ($e in $z.Entries) {
        if ($e.Name -eq '') { continue }          # папки создаём по путям
        [void]$list.Add($e)
    }
    return @{ Zip = $z; Entries = $list }
}

function Clear-Previous([string]$dir) {
    # убираем файлы прошлой версии, чужие не трогаем
    foreach ($junk in @('core', 'ZapretStudio.bat', 'ZapretStudio.vbs', $ExeName)) {
        $p = Join-Path $dir $junk
        if (Test-Path -LiteralPath $p) {
            Remove-Item -LiteralPath $p -Recurse -Force -ErrorAction SilentlyContinue
        }
    }
}

function Install-Files {
    param(
        [string]$Target,
        [scriptblock]$OnStep
    )

    # поверх папки с исходниками не ставим
    if ((Test-Path -LiteralPath (Join-Path $Target '_src')) -or
        (Test-Path -LiteralPath (Join-Path $Target 'core\_src'))) {
        throw 'это папка с исходниками проекта — выберите другую'
    }
    if (-not (Test-Path -LiteralPath $Target)) {
        [void](New-Item -ItemType Directory -Path $Target -Force)
    }
    Clear-Previous $Target

    $pack = Open-Pack
    $all = $pack.Entries
    $n = 0
    try {
        foreach ($e in $all) {
            $rel = $e.FullName.Replace('/', '\')
            $path = Join-Path $Target $rel
            $parent = Split-Path -Parent $path
            if ($parent -and -not (Test-Path -LiteralPath $parent)) {
                [void](New-Item -ItemType Directory -Path $parent -Force)
            }
            [IO.Compression.ZipFileExtensions]::ExtractToFile($e, $path, $true)
            $n++
            if ($OnStep) { & $OnStep $n $all.Count $e.Name | Out-Null }
        }
    } finally {
        $pack.Zip.Dispose()
    }
    return $n
}

function New-Shortcut([string]$Target, [string]$Exe) {
    $lnk = Join-Path ([Environment]::GetFolderPath('Desktop')) 'Zapret Studio.lnk'
    $ws = New-Object -ComObject WScript.Shell
    $l = $ws.CreateShortcut($lnk)
    $l.TargetPath = $Exe
    $l.WorkingDirectory = $Target
    $l.IconLocation = $Exe + ',0'
    $l.Description = 'Zapret Studio — обход блокировок'
    $l.Save()
    return $lnk
}

function Register-App([string]$Target, [string]$Exe) {
    # запись в «Программы и компоненты», иначе программу не удалить штатно
    $key = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\ZapretStudio'
    try {
        if (Test-Path -LiteralPath $key) { Remove-Item -LiteralPath $key -Recurse -Force }
        [void](New-Item -Path $key -Force)

        $size = 0
        try {
            $m = Get-ChildItem -LiteralPath $Target -Recurse -File |
                Measure-Object -Property Length -Sum
            if ($m.Sum) { $size = [int]($m.Sum / 1KB) }
        } catch { }

        $un = Join-Path $Target 'core\uninstall.exe'

        $str = @{
            DisplayName     = $VerName
            DisplayVersion  = $VerNum
            Publisher       = 'dadramus'
            InstallLocation = $Target
            DisplayIcon     = $Exe
            UninstallString = '"' + $un + '"'
            InstallDate     = (Get-Date -Format 'yyyyMMdd')
        }
        foreach ($k in $str.Keys) {
            [void](New-ItemProperty -Path $key -Name $k -Value $str[$k] -PropertyType String -Force)
        }

        [void](New-ItemProperty -Path $key -Name 'NoModify' -Value 1 -PropertyType DWord -Force)
        [void](New-ItemProperty -Path $key -Name 'NoRepair' -Value 1 -PropertyType DWord -Force)
        if ($size -gt 0) {
            [void](New-ItemProperty -Path $key -Name 'EstimatedSize' -Value $size -PropertyType DWord -Force)
        }
    } catch { }
}

# ------------------------------------------------------------------ тихий режим
if ($Silent) {
    if (-not $Dir) { throw 'нужен -Dir' }
    $count = Install-Files -Target $Dir
    $exe = Join-Path $Dir $ExeName
    if (-not (Test-Path -LiteralPath $exe)) { throw 'после распаковки нет запускатора' }
    Register-App -Target $Dir -Exe $exe
    "установлено файлов: $count"
    "запускатор: $exe"
    exit 0
}

# ------------------------------------------------------------------ окно
Add-Type -AssemblyName PresentationFramework
Add-Type -AssemblyName PresentationCore
Add-Type -AssemblyName WindowsBase
Add-Type -AssemblyName System.Windows.Forms

# Свой идентификатор процесса, иначе окно идёт под значком PowerShell.
try {
    Add-Type -Namespace ZS -Name Shell -MemberDefinition @'
[DllImport("shell32.dll", CharSet = CharSet.Unicode)]
public static extern int SetCurrentProcessExplicitAppUserModelID(string appId);
[DllImport("user32.dll", CharSet = CharSet.Unicode)]
public static extern IntPtr LoadImage(IntPtr hinst, string name, uint type, int cx, int cy, uint load);
[DllImport("user32.dll")]
public static extern IntPtr SendMessage(IntPtr hWnd, int msg, IntPtr wParam, IntPtr lParam);
'@
    [ZS.Shell]::SetCurrentProcessExplicitAppUserModelID('Dadramus.ZapretStudio.Setup') | Out-Null
} catch { }

$xaml = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="Установка Zapret Studio 2.7.1" Width="780" Height="640"
        WindowStyle="None" AllowsTransparency="True" Background="Transparent"
        WindowStartupLocation="CenterScreen" FontFamily="Segoe UI" FontSize="13"
        Foreground="#F3F4FA" UseLayoutRounding="True" SnapsToDevicePixels="True">
  <Window.Resources>
    <SolidColorBrush x:Key="SubBrush" Color="#9AA0B4"/>
    <SolidColorBrush x:Key="OkBrush" Color="#22C55E"/>
    <SolidColorBrush x:Key="ErrBrush" Color="#EF4444"/>

    <Style x:Key="Primary" TargetType="Button">
      <Setter Property="Background" Value="#7C5CFF"/>
      <Setter Property="Foreground" Value="#FFFFFF"/>
      <Setter Property="FontSize" Value="13"/>
      <Setter Property="FontWeight" Value="SemiBold"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="Button">
            <Border x:Name="b" Background="{TemplateBinding Background}" CornerRadius="10" Padding="24,12">
              <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="b" Property="Background" Value="#8E72FF"/></Trigger>
              <Trigger Property="IsPressed" Value="True"><Setter TargetName="b" Property="Background" Value="#6A4AE8"/></Trigger>
              <Trigger Property="IsEnabled" Value="False"><Setter TargetName="b" Property="Opacity" Value="0.4"/></Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>

    <Style x:Key="Ghost" TargetType="Button">
      <Setter Property="Background" Value="#14FFFFFF"/>
      <Setter Property="Foreground" Value="#F3F4FA"/>
      <Setter Property="FontSize" Value="12"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="Button">
            <Border x:Name="b" Background="{TemplateBinding Background}" CornerRadius="9"
                    BorderBrush="#1EFFFFFF" BorderThickness="1" Padding="16,9">
              <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="b" Property="Background" Value="#22FFFFFF"/></Trigger>
              <Trigger Property="IsEnabled" Value="False"><Setter TargetName="b" Property="Opacity" Value="0.4"/></Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>

    <Style x:Key="X" TargetType="Button">
      <Setter Property="Background" Value="Transparent"/>
      <Setter Property="Foreground" Value="#9AA0B4"/>
      <Setter Property="FontSize" Value="15"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="Button">
            <Border x:Name="b" Background="{TemplateBinding Background}" CornerRadius="8" Width="30" Height="30">
              <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True">
                <Setter TargetName="b" Property="Background" Value="#33EF4444"/>
                <Setter Property="Foreground" Value="#FFFFFF"/>
              </Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>

    <Style x:Key="Bar" TargetType="ProgressBar">
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="ProgressBar">
            <Border Background="#14FFFFFF" CornerRadius="3" ClipToBounds="True">
              <Grid>
                <Rectangle x:Name="PART_Track"/>
                <Rectangle x:Name="PART_Indicator" HorizontalAlignment="Left" Fill="#7C5CFF" RadiusX="3" RadiusY="3"/>
              </Grid>
            </Border>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>

    <Style TargetType="CheckBox">
      <Setter Property="Foreground" Value="#F3F4FA"/>
      <Setter Property="FontSize" Value="12.5"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="VerticalContentAlignment" Value="Center"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="CheckBox">
            <StackPanel Orientation="Horizontal" Background="Transparent">
              <Border x:Name="box" Width="20" Height="20" CornerRadius="6"
                      Background="#14FFFFFF" BorderBrush="#33FFFFFF" BorderThickness="1"
                      VerticalAlignment="Center">
                <Path x:Name="tick" Data="M 2,6.5 L 5,9.5 L 11,2.5"
                      Stroke="#FFFFFF" StrokeThickness="2"
                      StrokeStartLineCap="Round" StrokeEndLineCap="Round" StrokeLineJoin="Round"
                      HorizontalAlignment="Center" VerticalAlignment="Center"
                      Visibility="Collapsed"/>
              </Border>
              <ContentPresenter Margin="11,0,0,0" VerticalAlignment="Center"/>
            </StackPanel>
            <ControlTemplate.Triggers>
              <Trigger Property="IsChecked" Value="True">
                <Setter TargetName="box" Property="Background" Value="#7C5CFF"/>
                <Setter TargetName="box" Property="BorderBrush" Value="#7C5CFF"/>
                <Setter TargetName="tick" Property="Visibility" Value="Visible"/>
              </Trigger>
              <Trigger Property="IsMouseOver" Value="True">
                <Setter TargetName="box" Property="BorderBrush" Value="#80FFFFFF"/>
              </Trigger>
              <Trigger Property="IsEnabled" Value="False">
                <Setter Property="Opacity" Value="0.45"/>
              </Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
  </Window.Resources>

  <Border CornerRadius="16" BorderBrush="#26FFFFFF" BorderThickness="1">
    <Border.Background>
      <LinearGradientBrush StartPoint="0,0" EndPoint="1,1">
        <GradientStop Color="#1B1B28" Offset="0"/>
        <GradientStop Color="#12121A" Offset="0.55"/>
        <GradientStop Color="#151022" Offset="1"/>
      </LinearGradientBrush>
    </Border.Background>

    <Grid>
      <Grid.RowDefinitions>
        <RowDefinition Height="Auto"/>
        <RowDefinition Height="*"/>
        <RowDefinition Height="Auto"/>
      </Grid.RowDefinitions>

      <Grid x:Name="Bar2" Grid.Row="0" Background="Transparent">
        <StackPanel Orientation="Horizontal" Margin="26,20,0,0">
          <Border Width="36" Height="36" CornerRadius="11">
            <Border.Background>
              <LinearGradientBrush StartPoint="0,0" EndPoint="1,1">
                <GradientStop Color="#7C5CFF" Offset="0"/>
                <GradientStop Color="#4B2FD6" Offset="1"/>
              </LinearGradientBrush>
            </Border.Background>
            <TextBlock Text="ZS" FontSize="14" FontWeight="Bold" Foreground="#FFFFFF"
                       HorizontalAlignment="Center" VerticalAlignment="Center"/>
          </Border>
          <StackPanel Margin="12,1,0,0" VerticalAlignment="Center">
            <TextBlock Text="Zapret Studio 2.7.1" FontSize="14" FontWeight="Bold"/>
            <TextBlock Text="установка" FontSize="11" Foreground="#9AA0B4"/>
          </StackPanel>
        </StackPanel>
        <Button x:Name="BtnClose" Style="{StaticResource X}" Content="&#x2715;"
                HorizontalAlignment="Right" VerticalAlignment="Top" Margin="0,16,16,0"/>
      </Grid>

      <StackPanel Grid.Row="1" Margin="34,18,34,0">
        <TextBlock x:Name="Head" Text="Установка программы" FontSize="27" FontWeight="Bold"/>
        <TextBlock x:Name="Sub" FontSize="12.5" Foreground="#9AA0B4" TextWrapping="Wrap" Margin="0,8,0,0"
                   Text="Программа, стратегии и списки — в одной папке. Без архивов и лишних действий."/>

        <Border x:Name="CardDir" Background="#12FFFFFF" BorderBrush="#1EFFFFFF" BorderThickness="1"
                CornerRadius="13" Padding="18,15" Margin="0,22,0,0">
          <StackPanel>
            <TextBlock Text="КУДА УСТАНОВИТЬ" FontSize="10.5" FontWeight="Bold" Foreground="#7C5CFF"/>
            <Grid Margin="0,11,0,0">
              <Grid.ColumnDefinitions>
                <ColumnDefinition Width="*"/>
                <ColumnDefinition Width="Auto"/>
              </Grid.ColumnDefinitions>
              <Border Background="#0EFFFFFF" BorderBrush="#1EFFFFFF" BorderThickness="1" CornerRadius="9">
                <TextBox x:Name="TxtDir" Background="Transparent" BorderThickness="0"
                         Foreground="#F3F4FA" CaretBrush="#7C5CFF" Padding="11,10" FontSize="12"/>
              </Border>
              <Button x:Name="BtnBrowse" Grid.Column="1" Style="{StaticResource Ghost}"
                      Content="Обзор…" Margin="8,0,0,0"/>
            </Grid>
            <TextBlock FontSize="11" Foreground="#9AA0B4" TextWrapping="Wrap" Margin="0,9,0,0"
                       Text="Можно поставить в любую папку. Права администратора для установки не нужны."/>
          </StackPanel>
        </Border>

        <Border x:Name="CardList" Background="#12FFFFFF" BorderBrush="#1EFFFFFF" BorderThickness="1"
                CornerRadius="13" Padding="18,15" Margin="0,12,0,0">
          <StackPanel>
            <TextBlock Text="ЧТО БУДЕТ УСТАНОВЛЕНО" FontSize="10.5" FontWeight="Bold" Foreground="#7C5CFF"/>
            <Grid Margin="0,12,0,0">
              <Grid.ColumnDefinitions>
                <ColumnDefinition Width="*"/>
                <ColumnDefinition Width="Auto"/>
              </Grid.ColumnDefinitions>
              <StackPanel>
                <TextBlock Text="Программа и движок обхода" FontSize="12.5"/>
                <TextBlock Text="Стратегии обхода — 22 готовых" FontSize="12.5" Margin="0,7,0,0"/>
                <TextBlock Text="Списки доменов и адресов" FontSize="12.5" Margin="0,7,0,0"/>
                <TextBlock Text="WARP — резервный туннель" FontSize="12.5" Margin="0,7,0,0"/>
              </StackPanel>
              <TextBlock x:Name="TxtSize" Grid.Column="1" Foreground="#9AA0B4" FontSize="12"
                         HorizontalAlignment="Right" VerticalAlignment="Top" Text=""/>
            </Grid>
            <TextBlock x:Name="TxtCount" FontSize="11" Foreground="#9AA0B4" Margin="0,10,0,0" Text=""/>
          </StackPanel>
        </Border>

        <StackPanel x:Name="RowChecks" Orientation="Horizontal" Margin="2,16,0,0">
          <CheckBox x:Name="ChkShortcut" Content="Ярлык на рабочем столе" IsChecked="True"/>
          <CheckBox x:Name="ChkRun" Content="Запустить после установки" IsChecked="True" Margin="28,0,0,0"/>
        </StackPanel>
      </StackPanel>

      <Grid Grid.Row="2" Margin="34,16,34,24">
        <Grid.RowDefinitions>
          <RowDefinition Height="Auto"/>
          <RowDefinition Height="Auto"/>
        </Grid.RowDefinitions>
        <TextBlock x:Name="TxtStatus" Grid.Row="0" FontSize="11.5" Foreground="#9AA0B4"
                   Margin="2,0,0,10" Text="Готово к установке"/>
        <Grid Grid.Row="1">
          <ProgressBar x:Name="Bar" Style="{StaticResource Bar}" Height="6" VerticalAlignment="Center"
                       Margin="0,0,190,0" Minimum="0" Maximum="100" Value="0"/>
          <Button x:Name="BtnInstall" Style="{StaticResource Primary}" Content="Установить"
                  HorizontalAlignment="Right" MinWidth="164"/>
        </Grid>
      </Grid>
    </Grid>
  </Border>
</Window>
'@

$Win = [Windows.Markup.XamlReader]::Parse($xaml)

foreach ($n in @('Bar2','BtnClose','Head','Sub','CardDir','CardList','TxtDir','BtnBrowse','TxtSize','TxtCount','RowChecks','ChkShortcut','ChkRun','TxtStatus','Bar','BtnInstall')) {
    Set-Variable -Name $n -Value $Win.FindName($n) -Scope Script
}

$BrushSub = $Win.FindResource('SubBrush')
$BrushOk = $Win.FindResource('OkBrush')
$BrushErr = $Win.FindResource('ErrBrush')

# Значок окна берём из файла рядом со скриптом, запасной вариант — из самого установщика.
$script:IconSet = $false
if ($Icon -and (Test-Path -LiteralPath $Icon)) {
    try {
        $bytes = [IO.File]::ReadAllBytes($Icon)
        $ms = New-Object System.IO.MemoryStream
        $ms.Write($bytes, 0, $bytes.Length)
        $ms.Position = 0
        $dec = [System.Windows.Media.Imaging.IconBitmapDecoder]::new(
            $ms,
            [System.Windows.Media.Imaging.BitmapCreateOptions]::None,
            [System.Windows.Media.Imaging.BitmapCacheOption]::OnLoad)
        $Win.Icon = $dec.Frames[0]
        $script:IconSet = $true
    } catch { }
}
if (-not $script:IconSet -and $Stub -and (Test-Path -LiteralPath $Stub)) {
    try {
        Add-Type -AssemblyName System.Drawing
        $ico = [System.Drawing.Icon]::ExtractAssociatedIcon($Stub)
        if ($ico) {
            $Win.Icon = [System.Windows.Interop.Imaging]::CreateBitmapSourceFromHIcon(
                $ico.Handle,
                [System.Windows.Int32Rect]::Empty,
                [System.Windows.Media.Imaging.BitmapSizeOptions]::FromEmptyOptions())
        }
    } catch { }
}

# WM_SETICON на само окно: иначе панель задач показывает значок процесса.
$script:IconPath = $Icon
$Win.Add_Loaded({
    try {
        if (-not ($script:IconPath -and (Test-Path -LiteralPath $script:IconPath))) { return }
        $h = [System.Windows.Interop.WindowInteropHelper]::new($Win).Handle
        $big = [ZS.Shell]::LoadImage([IntPtr]::Zero, $script:IconPath, 1, 32, 32, 0x10)
        $small = [ZS.Shell]::LoadImage([IntPtr]::Zero, $script:IconPath, 1, 16, 16, 0x10)
        if ($big -ne [IntPtr]::Zero) { [void][ZS.Shell]::SendMessage($h, 0x0080, [IntPtr]1, $big) }
        if ($small -ne [IntPtr]::Zero) { [void][ZS.Shell]::SendMessage($h, 0x0080, [IntPtr]0, $small) }
    } catch { }
})

$script:TotalFiles = 0
$script:TotalBytes = 0
try {
    $pack = Open-Pack
    $script:TotalFiles = $pack.Entries.Count
    foreach ($e in $pack.Entries) { $script:TotalBytes += $e.Length }
    $pack.Zip.Dispose()
} catch { }
$TxtSize.Text = ('{0:N1} МБ' -f ($script:TotalBytes / 1MB))
$TxtCount.Text = ('Всего {0} файлов · {1:N1} МБ' -f $script:TotalFiles, ($script:TotalBytes / 1MB))

if (-not $Dir) { $Dir = Join-Path $env:LOCALAPPDATA 'Programs\Zapret Studio' }
$TxtDir.Text = $Dir

# ------------------------------------------------------------------ поведение
$script:Phase = 'idle'

$Bar2.Add_MouseLeftButtonDown({ try { $Win.DragMove() } catch { } })
$BtnClose.Add_Click({ $Win.Close() })
$Win.Add_KeyDown({ if ($_.Key -eq 'Escape') { $Win.Close() } })

$BtnBrowse.Add_Click({
    $dlg = New-Object System.Windows.Forms.FolderBrowserDialog
    $dlg.Description = 'Куда установить Zapret Studio'
    $dlg.ShowNewFolderButton = $true
    try { $dlg.SelectedPath = $TxtDir.Text } catch { }
    if ($dlg.ShowDialog() -eq [System.Windows.Forms.DialogResult]::OK) {
        $pick = $dlg.SelectedPath
        # диск или общая папка — ставим внутрь своей подпапки
        if ((Split-Path -Leaf $pick) -notmatch '(?i)zapret') {
            $pick = Join-Path $pick 'Zapret Studio'
        }
        $TxtDir.Text = $pick
    }
})

function Pump {
    try { $Win.Dispatcher.Invoke([Action]{}, [System.Windows.Threading.DispatcherPriority]::Background) } catch { }
}

$BtnInstall.Add_Click({
    if ($script:Phase -eq 'done') { $Win.Close(); return }
    if ($script:Phase -eq 'busy') { return }

    $target = $TxtDir.Text.Trim().Trim('"')
    if (-not $target) { $TxtStatus.Text = 'Укажите папку для установки'; return }

    $script:Phase = 'busy'
    $BtnInstall.IsEnabled = $false
    $BtnBrowse.IsEnabled = $false
    $TxtDir.IsEnabled = $false
    $ChkShortcut.IsEnabled = $false
    $ChkRun.IsEnabled = $false
    $TxtStatus.Foreground = $BrushSub

    try {
        $TxtStatus.Text = 'Распаковка…'
        Pump

        $step = {
            param($i, $all, $name)
            $Bar.Value = [math]::Round(($i / $all) * 100)
            $TxtStatus.Text = ('Распаковка: {0}   ({1} из {2})' -f $name, $i, $all)
            if (($i % 3) -eq 0) { Pump }
        }
        $count = Install-Files -Target $target -OnStep $step

        $exe = Join-Path $target $ExeName
        if (-not (Test-Path -LiteralPath $exe)) { throw 'после распаковки не найден запускатор' }

        if ($ChkShortcut.IsChecked) {
            $TxtStatus.Text = 'Создаю ярлык…'
            Pump
            try { [void](New-Shortcut -Target $target -Exe $exe) } catch { }
        }

        Register-App -Target $target -Exe $exe

        $Bar.Value = 100
        $TxtStatus.Foreground = $BrushOk
        $TxtStatus.Text = ('Готово. Установлено файлов: {0}' -f $count)

        $Head.Text = 'Установлено'
        $Sub.Text = ('Программа лежит в {0}. Запускать можно ярлыком или файлом «{1}».' -f $target, $ExeName)
        $CardDir.Visibility = 'Collapsed'
        $CardList.Visibility = 'Collapsed'
        $RowChecks.Visibility = 'Collapsed'
        $BtnInstall.Content = 'Закрыть'
        $BtnInstall.IsEnabled = $true
        $script:Phase = 'done'

        if ($ChkRun.IsChecked) {
            Pump
            Start-Process -FilePath $exe -WorkingDirectory $target
            Start-Sleep -Milliseconds 500
            $Win.Close()
        }
    } catch {
        $script:Phase = 'idle'
        $TxtStatus.Foreground = $BrushErr
        $TxtStatus.Text = 'Не удалось установить: ' + $_.Exception.Message
        $BtnInstall.IsEnabled = $true
        $BtnBrowse.IsEnabled = $true
        $TxtDir.IsEnabled = $true
        $ChkShortcut.IsEnabled = $true
        $ChkRun.IsEnabled = $true
    }
})

[void]$Win.ShowDialog()
