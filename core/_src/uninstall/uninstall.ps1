param(
    [string]$Root,
    [string]$Icon
)

# Окно удаления Zapret Studio.

$ErrorActionPreference = 'Stop'

Add-Type -AssemblyName PresentationFramework
Add-Type -AssemblyName PresentationCore
Add-Type -AssemblyName WindowsBase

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
    [ZS.Shell]::SetCurrentProcessExplicitAppUserModelID('Dadramus.ZapretStudio.Uninstall') | Out-Null
} catch { }

$xaml = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="Удаление Zapret Studio 2.7.1" Width="660" Height="540"
        WindowStyle="None" AllowsTransparency="True" Background="Transparent"
        WindowStartupLocation="CenterScreen" FontFamily="Segoe UI" FontSize="13"
        Foreground="#F3F4FA" UseLayoutRounding="True" SnapsToDevicePixels="True">
  <Window.Resources>
    <SolidColorBrush x:Key="SubBrush" Color="#9AA0B4"/>
    <SolidColorBrush x:Key="OkBrush" Color="#22C55E"/>

    <Style x:Key="Danger" TargetType="Button">
      <Setter Property="Background" Value="#E5484D"/>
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
              <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="b" Property="Background" Value="#F0605F"/></Trigger>
              <Trigger Property="IsPressed" Value="True"><Setter TargetName="b" Property="Background" Value="#C93A3F"/></Trigger>
              <Trigger Property="IsEnabled" Value="False"><Setter TargetName="b" Property="Opacity" Value="0.4"/></Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>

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
      <Setter Property="FontSize" Value="12.5"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="Button">
            <Border x:Name="b" Background="{TemplateBinding Background}" CornerRadius="9"
                    BorderBrush="#1EFFFFFF" BorderThickness="1" Padding="20,11">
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
        <GradientStop Color="#1A1020" Offset="1"/>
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
            <TextBlock Text="удаление" FontSize="11" Foreground="#9AA0B4"/>
          </StackPanel>
        </StackPanel>
        <Button x:Name="BtnClose" Style="{StaticResource X}" Content="&#x2715;"
                HorizontalAlignment="Right" VerticalAlignment="Top" Margin="0,16,16,0"/>
      </Grid>

      <StackPanel Grid.Row="1" Margin="34,20,34,0">
        <TextBlock x:Name="Head" Text="Удаление программы" FontSize="26" FontWeight="Bold"/>
        <TextBlock x:Name="Sub" FontSize="12.5" Foreground="#9AA0B4" TextWrapping="Wrap" Margin="0,8,0,0"
                   Text="Программа будет удалена с этого компьютера. Отменить это нельзя."/>

        <Border x:Name="CardList" Background="#12FFFFFF" BorderBrush="#1EFFFFFF" BorderThickness="1"
                CornerRadius="13" Padding="18,16" Margin="0,22,0,0">
          <StackPanel>
            <TextBlock Text="ЧТО БУДЕТ УДАЛЕНО" FontSize="10.5" FontWeight="Bold" Foreground="#7C5CFF"/>

            <StackPanel Orientation="Horizontal" Margin="0,13,0,0">
              <Border Width="6" Height="6" CornerRadius="3" Background="#EF4444" VerticalAlignment="Center"/>
              <TextBlock Text="Файлы программы и движок обхода" FontSize="12.5" Margin="11,0,0,0"/>
            </StackPanel>
            <StackPanel Orientation="Horizontal" Margin="0,9,0,0">
              <Border Width="6" Height="6" CornerRadius="3" Background="#EF4444" VerticalAlignment="Center"/>
              <TextBlock Text="Ярлык на рабочем столе" FontSize="12.5" Margin="11,0,0,0"/>
            </StackPanel>
            <StackPanel Orientation="Horizontal" Margin="0,9,0,0">
              <Border Width="6" Height="6" CornerRadius="3" Background="#EF4444" VerticalAlignment="Center"/>
              <TextBlock Text="Автозапуск и задача планировщика" FontSize="12.5" Margin="11,0,0,0"/>
            </StackPanel>
            <StackPanel Orientation="Horizontal" Margin="0,9,0,0">
              <Border Width="6" Height="6" CornerRadius="3" Background="#EF4444" VerticalAlignment="Center"/>
              <TextBlock Text="Запись в списке установленных программ" FontSize="12.5" Margin="11,0,0,0"/>
            </StackPanel>

            <Border Height="1" Background="#14FFFFFF" Margin="0,15,0,14"/>

            <CheckBox x:Name="ChkSettings" Content="Удалить также настройки и журналы"/>
            <TextBlock FontSize="11" Foreground="#9AA0B4" Margin="31,7,0,0" TextWrapping="Wrap"
                       Text="Папка %APPDATA%\ZapretStudio. Если оставить — при следующей установке всё сохранится."/>
          </StackPanel>
        </Border>
      </StackPanel>

      <Grid Grid.Row="2" Margin="34,18,34,24">
        <Grid.RowDefinitions>
          <RowDefinition Height="Auto"/>
          <RowDefinition Height="Auto"/>
        </Grid.RowDefinitions>
        <TextBlock x:Name="TxtStatus" Grid.Row="0" FontSize="11.5" Foreground="#9AA0B4"
                   Margin="2,0,0,12" Text="Готово к удалению"/>
        <StackPanel Grid.Row="1" Orientation="Horizontal" HorizontalAlignment="Right">
          <Button x:Name="BtnCancel" Style="{StaticResource Ghost}" Content="Отмена" MinWidth="120"/>
          <Button x:Name="BtnDelete" Style="{StaticResource Danger}" Content="Удалить"
                  MinWidth="164" Margin="10,0,0,0"/>
        </StackPanel>
      </Grid>
    </Grid>
  </Border>
</Window>
'@

$Win = [Windows.Markup.XamlReader]::Parse($xaml)

foreach ($n in @('Bar2','BtnClose','Head','Sub','CardList','ChkSettings','TxtStatus','BtnCancel','BtnDelete')) {
    Set-Variable -Name $n -Value $Win.FindName($n) -Scope Script
}

$BrushSub = $Win.FindResource('SubBrush')
$BrushOk = $Win.FindResource('OkBrush')

# Значок окна.
$script:IconPath = $Icon
$Win.Add_Loaded({
    try {
        if (-not ($script:IconPath -and (Test-Path -LiteralPath $script:IconPath))) { return }
        $bytes = [IO.File]::ReadAllBytes($script:IconPath)
        $ms = New-Object System.IO.MemoryStream
        $ms.Write($bytes, 0, $bytes.Length)
        $ms.Position = 0
        $dec = [System.Windows.Media.Imaging.IconBitmapDecoder]::new(
            $ms,
            [System.Windows.Media.Imaging.BitmapCreateOptions]::None,
            [System.Windows.Media.Imaging.BitmapCacheOption]::OnLoad)
        $Win.Icon = $dec.Frames[0]

        $h = [System.Windows.Interop.WindowInteropHelper]::new($Win).Handle
        $big = [ZS.Shell]::LoadImage([IntPtr]::Zero, $script:IconPath, 1, 32, 32, 0x10)
        $small = [ZS.Shell]::LoadImage([IntPtr]::Zero, $script:IconPath, 1, 16, 16, 0x10)
        if ($big -ne [IntPtr]::Zero) { [void][ZS.Shell]::SendMessage($h, 0x0080, [IntPtr]1, $big) }
        if ($small -ne [IntPtr]::Zero) { [void][ZS.Shell]::SendMessage($h, 0x0080, [IntPtr]0, $small) }
    } catch { }
})

$Bar2.Add_MouseLeftButtonDown({ try { $Win.DragMove() } catch { } })
$BtnClose.Add_Click({ $Win.Close() })
$BtnCancel.Add_Click({ if ($script:Phase -ne 'busy') { $Win.Close() } })
$Win.Add_KeyDown({ if ($_.Key -eq 'Escape') { $Win.Close() } })

$script:Phase = 'idle'
$script:CleanupStarted = $false

function Quiet([string]$file, [string[]]$argv) {
    try {
        $p = Start-Process -FilePath $file -ArgumentList $argv -WindowStyle Hidden -Wait -PassThru -ErrorAction Stop
        return $p.ExitCode
    } catch { return -1 }
}

function Remove-Leftovers {
    # закрываем то, что может держать файлы
    [void](Quiet 'taskkill.exe' @('/F', '/IM', 'winws2.exe'))
    [void](Quiet 'taskkill.exe' @('/F', '/IM', 'winws.exe'))
    [void](Quiet 'taskkill.exe' @('/F', '/IM', 'usque.exe'))
    try {
        Get-CimInstance Win32_Process -Filter "Name='powershell.exe'" -ErrorAction SilentlyContinue |
            Where-Object { $_.CommandLine -like '*ZapretStudio.ps1*' } |
            ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }
    } catch { }

    # задачи планировщика: автозапуск и запуск с правами
    [void](Quiet 'schtasks.exe' @('/delete', '/tn', 'ZapretStudio', '/f'))
    try {
        Get-ScheduledTask -TaskName 'ZapretStudio.Launch*' -ErrorAction SilentlyContinue |
            ForEach-Object { Unregister-ScheduledTask -TaskName $_.TaskName -Confirm:$false -ErrorAction SilentlyContinue }
    } catch { }

    # ярлык
    try {
        $lnk = Join-Path ([Environment]::GetFolderPath('Desktop')) 'Zapret Studio.lnk'
        if (Test-Path -LiteralPath $lnk) { Remove-Item -LiteralPath $lnk -Force -ErrorAction SilentlyContinue }
    } catch { }

    # запись в списке установленных программ
    [void](Quiet 'reg.exe' @('delete', 'HKCU\Software\Microsoft\Windows\CurrentVersion\Uninstall\ZapretStudio', '/f'))

    # настройки — только по согласию
    if ($ChkSettings.IsChecked) {
        try {
            $d = Join-Path $env:APPDATA 'ZapretStudio'
            if (Test-Path -LiteralPath $d) { Remove-Item -LiteralPath $d -Recurse -Force -ErrorAction SilentlyContinue }
        } catch { }
    }
}

function Start-Cleanup {
    if ($script:CleanupStarted) { return }
    $script:CleanupStarted = $true
    try {
        $bat = Join-Path $env:TEMP 'zs-remove-files.cmd'
        $lines = @(
            '@echo off',
            'timeout /t 3 /nobreak >nul',
            'rmdir /s /q "' + $Root + '"',
            'del "%~f0"'
        )
        [IO.File]::WriteAllText($bat, ($lines -join "`r`n"), [Text.Encoding]::GetEncoding(866))
        Start-Process -FilePath $bat -WindowStyle Hidden
    } catch { }
}

$BtnDelete.Add_Click({
    if ($script:Phase -eq 'done') { $Win.Close(); return }
    if ($script:Phase -eq 'busy') { return }

    $script:Phase = 'busy'
    $BtnDelete.IsEnabled = $false
    $BtnCancel.IsEnabled = $false
    $ChkSettings.IsEnabled = $false
    $TxtStatus.Foreground = $BrushSub
    $TxtStatus.Text = 'Удаляю…'
    try { $Win.Dispatcher.Invoke([Action]{}, [System.Windows.Threading.DispatcherPriority]::Background) } catch { }

    Remove-Leftovers

    $script:Phase = 'done'
    $Head.Text = 'Удалено'
    if ($ChkSettings.IsChecked) {
        $Sub.Text = 'Программа удалена с этого компьютера вместе с настройками.'
    } else {
        $Sub.Text = 'Программа удалена с этого компьютера. Настройки сохранены в %APPDATA%\ZapretStudio.'
    }
    $CardList.Visibility = 'Collapsed'
    $TxtStatus.Foreground = $BrushOk
    $TxtStatus.Text = 'Готово. Осталось закрыть это окно.'
    $BtnCancel.Visibility = 'Collapsed'
    $BtnDelete.Content = 'Закрыть'
    $BtnDelete.Style = $Win.FindResource('Primary')
    $BtnDelete.IsEnabled = $true
})

$Win.Add_Closing({
    if ($script:Phase -eq 'done') { Start-Cleanup }
})

[void]$Win.ShowDialog()
