**Стек:** Rust + Direct2D. PowerShell в рантайме 2.8 не используется.

<div align="center">

<img src="docs/banner-v2.8.png" alt="Zapret Studio 2.8" width="100%">

# Zapret Studio 2.8

**Графическая оболочка для zapret — теперь на Rust.** Одна кнопка вместо двадцати `.bat`, подбор стратегии, слежение за связью, автовосстановление и резервный туннель WARP в одном окне.

[![Release](https://img.shields.io/github/v/release/dadramus/ZapretStudio?style=for-the-badge&color=00A100&label=%D0%A0%D0%B5%D0%BB%D0%B8%D0%B7)](https://github.com/dadramus/ZapretStudio/releases/latest)
[![Downloads](https://img.shields.io/github/downloads/dadramus/ZapretStudio/total?style=for-the-badge&color=2EA043&label=%D0%A1%D0%BA%D0%B0%D1%87%D0%B0%D0%BB%D0%B8)](https://github.com/dadramus/ZapretStudio/releases)
[![Stars](https://img.shields.io/github/stars/dadramus/ZapretStudio?style=for-the-badge&color=F5C542&label=%D0%97%D0%B2%D1%91%D0%B7%D0%B4%D1%8B)](https://github.com/dadramus/ZapretStudio/stargazers)
[![Windows](https://img.shields.io/badge/Windows-10%20%7C%2011-0078D4?style=for-the-badge&logo=windows&logoColor=white)](https://github.com/dadramus/ZapretStudio/releases/latest)
[![Rust](https://img.shields.io/badge/Rust-Direct2D-CE422B?style=for-the-badge&logo=rust&logoColor=white)](https://www.rust-lang.org/)
[![Telemetry](https://img.shields.io/badge/%D1%82%D0%B5%D0%BB%D0%B5%D0%BC%D0%B5%D1%82%D1%80%D0%B8%D1%8F-%D0%BD%D0%BE%D0%BB%D1%8C-success?style=for-the-badge)](https://github.com/dadramus/ZapretStudio)

[⬇️ **Скачать 2.8**](https://github.com/dadramus/ZapretStudio/releases/latest) · [🌐 Сайт](https://zapret-studio.web.app) · [🐛 Ошибки](https://github.com/dadramus/ZapretStudio/issues)

</div>

---

## 🚀 Что нового в 2.8

- **Оболочка переписана на Rust + Direct2D.** Окно открывается почти мгновенно, интерфейс отзывчивее, программа легче. PowerShell в рантайме больше не нужен.
- **Подбор стал честным.** Сервис считается рабочим, если ответил хотя бы один его адрес — больше нет ложных «YouTube 1/3» при живом видео. Таймаут подстраивается под самый быстрый ответ.
- **Слежение и автопочинка работают.** Раз в 1–5 минут проверяются выбранные сервисы; при сбое обход перезапускается, затем включается другая стратегия.
- **Пинг по ICMP.** Как в 2.7.1: сначала ICMP, иначе TCP. Меряются только выбранные сервисы, главный — первым.
- **WARP доведён до рабочего состояния.** Маршрут в туннель ставится через шлюз адаптера (`172.16.0.1`), подключение подтверждается запросом Cloudflare (`warp=on`). При отключении настройки ПК возвращаются, остановленные VPN-службы запускаются.
- **«Настроить ПК под WARP»** — с подтверждением и откатом: DNS Cloudflare, правила брандмауэра, отключение «умного» разрешения имён.
- **Обновление с 2.7.1** — установщик убирает старый `ZapretStudio.ps1`, временные стратегии и задачи планировщика, настройки сохраняются.
- **Портативный профиль** — установка в новую папку даёт чистый первый запуск; удалил папку — ушли и настройки.
- **Тихая установка:** `Setup.exe /S /D=C:\Zapret Studio`.

## 🖼️ Как это выглядит

<div align="center">

<img src="docs/screenshots/main-2.8.png" alt="Главное окно Zapret Studio 2.8" width="880">

*Главное окно: карточки стратегий с процентами и пингом, статус обхода, живой журнал.*

</div>

## 📦 Установка

| Вариант | Файл | Размер | Что внутри |
|---|---|---|---|
| **Полный** | `Zapret Studio 2.8 Setup.exe` | 20,6 МБ | Оболочка, движок `winws2`, 24 стратегии, WARP |
| **LITE** | `Zapret Studio 2.8 LITE.exe` | 16,0 МБ | Только оболочка и WARP; движок — из вашей сборки zapret |

1. Скачайте установщик со [страницы релизов](https://github.com/dadramus/ZapretStudio/releases/latest).
2. Поставьте в папку **без кириллицы**, например `C:\Zapret Studio`.
3. Запустите с ярлыка и разрешите права администратора — они нужны драйверу WinDivert.
4. Нажмите **«Подбор»** — программа проверит стратегии и поставит лучшую первой.

> В папке установки всегда ровно два элемента: `Zapret Studio 2.8.exe` и `core`. Ничего лишнего.

## 🛡️ WARP

- Встроенный клиент MASQUE (usque) — ставить ничего не нужно.
- Подключение подтверждается реальным запросом к Cloudflare, а не наличием процесса.
- Если провайдер режет UDP, программа сама пробует порт 500 и другой SNI.
- **«Настроить ПК под WARP»** — остановит мешающие VPN-службы, поставит DNS Cloudflare, откроет usque в брандмауэре. Всё обратимо кнопкой «Откатить настройку».
- Туннель IPv4-only: IPv6 и локальный DNS могут идти напрямую.

## 🤔 Это не вирус?

- **Код оболочки — нативный Rust**, без скрытых скриптов и телеметрии.
- **Права администратора** нужны драйверу WinDivert: его использует сам zapret.
- **Сеть** используется только для проверки доступности сайтов, которые **вы** выбрали.
- **Подпись:** у проекта самоподписанный сертификат, поэтому SmartScreen покажет «Неизвестный издатель». Сверяйте SHA-256 из `SHA256SUMS.txt`.

## 🙏 Что здесь моё, а что нет

| Компонент | Автор | Лицензия |
|---|---|---|
| Оболочка, интерфейс, подбор, слежение, WARP-панель | **dadramus** | проприетарная |
| [zapret-discord-youtube](https://github.com/Flowseal/zapret-discord-youtube) | Flowseal | MIT |
| [zapret](https://github.com/bol-van/zapret) (`winws2`) | bol-van | MIT |
| [WinDivert](https://github.com/basil00/WinDivert) | basil00 | LGPL-3.0 / GPL-2.0 |
| [usque](https://github.com/Diniboy1123/usque) | Diniboy1123 | MIT |
| [Wintun](https://www.wintun.net/) | WireGuard | Prebuilt Binaries |
| [Cloudflare WARP](https://1.1.1.1) | Cloudflare, Inc. | свои условия |

**Zapret мне не принадлежит.** Я не автор движка, стратегий и драйвера. Оболочка их запускает и проверяет результат.

## ❓ Частые вопросы

**Windows пишет «Неизвестный издатель»** — у проекта нет платной подписи. Сверьте SHA-256 и проверьте файл на VirusTotal.

**«winws не запустился»** — права администратора, антивирус, содержимое `core\bin`, отсутствие второго VPN/WinDivert.

**WARP не подключается** — нажмите «Настроить ПК под WARP», проверьте журналы. Чаще всего мешает другой VPN или антивирус.

**Как удалить** — `core\uninstall.exe` или «Параметры → Приложения». Настройки спросит отдельно.

## 🐾 Помощь автору

Программа бесплатная. Если хочется сказать «спасибо» — помогите тем, кто не может попросить: [фонд помощи животным](https://priyutino-fond.ru/). Или поставьте ⭐ репозиторию.

## 📜 Лицензия

© 2026 **dadramus**, все права защищены. Бесплатное личное использование и передача неизменённой копии разрешены. Продажа, удаление авторства и распространение изменённых версий под именем Zapret Studio — только с письменного согласия автора. Полные условия — в [`core/legal/LICENSE.txt`](core/legal/LICENSE.txt).

---

<div align="center">

## 🇬🇧 English

**Zapret Studio** is a Windows GUI for [zapret-discord-youtube](https://github.com/Flowseal/zapret-discord-youtube), rewritten in **Rust + Direct2D**. One-click launch, automatic strategy finder, connection monitoring, auto-recovery and built-in Cloudflare WARP (MASQUE). No telemetry.

Download the full or LITE installer from [Releases](https://github.com/dadramus/ZapretStudio/releases/latest). Windows 10/11, administrator rights required for the WinDivert driver.

© 2026 dadramus · help in creation — KolRau

</div>