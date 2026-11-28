# fama vpn — iOS бета (исходники)

SwiftUI-приложение: тёмный дизайн, подписки VLESS + Reality, список серверов,
тест пинга, профиль VPN через NetworkExtension.

## Честно о сборке .ipa

Собрать и подписать `.ipa` можно **только на macOS с Xcode** (нужен Apple ID /
Developer-аккаунт). На Windows это невозможно — компилятор iOS и подпись Apple
доступны лишь в среде Apple. Здесь лежит готовый к сборке проект-исходник.

## Быстрая сборка (macOS)

1. Установите XcodeGen:
   ```
   brew install xcodegen
   ```
2. В папке `ios/` выполните:
   ```
   xcodegen generate
   open FamaVPN.xcodeproj
   ```
3. В Xcode: выберите свою Team (Signing & Capabilities), проверьте Bundle ID.
4. Подключите iPhone, выберите его как устройство и нажмите Run.

### Вариант без Mac
Используйте облачный macOS-раннер (GitHub Actions, macos-14) — можно добавить
workflow `xcodebuild -scheme FamaVPN -sdk iphoneos archive`, далее экспорт
unsigned `.ipa`. Подпись всё равно потребуется для установки на устройство.

## Что уже работает в бете

- Импорт подписок: `https://…` (base64) и `vless://…` (включая несколько ссылок).
- Разбор транспортов: `tcp`, `ws`, `grpc`, `xhttp`, `httpupgrade`;
  `security=reality/tls/none`, `pbk/sid/sni/fp/flow/path/host/serviceName/alpn`.
- Список серверов, выбор, удаление, сохранение в UserDefaults.
- Тест пинга: TCP-задержка до сервера (по одному и для всех).
- Интерфейс: круглая кнопка, закруглённые карточки, нижняя навигация.

## Что нужно доработать для реального туннеля

VPN на iOS обязан работать через **NetworkExtension (Packet Tunnel Provider)**.
Требуется:

1. Добавить target **Packet Tunnel Extension** (Network Extension).
2. Встроить движок VLESS/Reality: например, **sing-box** (open source, есть
   готовый PacketTunnelProvider) или собрать Xray как статическую библиотеку.
3. Передать конфиг из `TunnelManager.configuration(for:)` в провайдер.
4. Включить capability «Network Extensions» и App Group в Apple Developer.

`TunnelManager.swift` уже готовит профиль и передаёт все параметры сервера —
остаётся подключить провайдер с движком.

## Структура

```
ios/
  project.yml                 конфиг XcodeGen
  FamaVPN/
    FamaVPNApp.swift          точка входа
    ContentView.swift         интерфейс (3 вкладки, кнопка, импорт)
    Models.swift              модель сервера + парсер подписок
    Store.swift               хранение серверов/настроек
    PingService.swift         TCP-пинг
    TunnelManager.swift       профиль NetworkExtension
    Theme.swift               цвета и стили
    Info.plist, FamaVPN.entitlements
```

## Примечание

Код написан под iOS 15+ и не проверялся компиляцией в среде Windows —
сборку нужно выполнить в Xcode. Для реального трафика обязательна интеграция
движка туннеля (см. выше).
