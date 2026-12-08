# Clash Royale Next

Стилизованная 3D арена-баттлер в духе Clash Royale / Brawl Stars на **Godot 4**.
Сборка под iOS — автоматически на **GitHub Actions**.

## Статус

🚧 MVP-каркас: арена, башни, эликсир, карты, спавн юнитов, ИИ против бота.
Мультиплеер, магазин, кланы — следующие этапы.

## Стек

- **Движок:** Godot 4.3 (GL Compatibility — хорошо работает на iOS)
- **Язык:** GDScript
- **CI:** GitHub Actions (`macos-latest`) → экспорт Xcode-проекта / `.ipa`
- **Платформа:** iOS (iPhone, портретная ориентация)

## Как запустить локально

1. Установи Godot 4.3+ с https://godotengine.org/download
2. Открой папку проекта в Godot (файл `project.godot`)
3. Нажми F5 — запустится арена

## Как собрать под iOS (GitHub Actions)

Workflow: `.github/workflows/ios-build.yml`

### Без Apple Developer аккаунта (только симулятор)
Просто запушь в `main` или запусти workflow вручную (Actions → iOS Build → Run workflow).
Артефакт — Xcode-проект, который можно открыть в Xcode и запустить в симуляторе.

### С Apple Developer аккаунтом (на реальный iPhone / TestFlight)
Нужно добавить в **Settings → Secrets and variables → Actions** репозитория:

| Secret | Что это |
|---|---|
| `APPLE_CERTIFICATE_P12` | Сертификат Distribution (base64) |
| `APPLE_CERTIFICATE_PASSWORD` | Пароль от сертификата |
| `APPLE_PROVISIONING_PROFILE` | Provisioning Profile (base64) |
| `APPLE_TEAM_ID` | Team ID из Apple Developer |
| `KEYCHAIN_PASSWORD` | Любой пароль для временного keychain на раннере |

После этого workflow соберёт подписанный `.ipa` и загрузит его как артефакт.
Для загрузки в TestFlight — следующий шаг (добавляется `altool` / `fastlane`).

> Apple Developer стоит $99/год. Без него на реальное устройство не поставить, только симулятор.

## Структура

```
project.godot          — конфиг Godot 4
export_presets.cfg     — пресет экспорта iOS
scenes/
  main.tscn            — главная сцена (арена + UI)
scripts/
  main.gd              — контроллер арены: эликсир, спавн, победа/поражение
  tower.gd             — башня: HP, стрельба по врагам
  troop.gd             — юнит: движение к башне, атака
  card.gd              — карта в руке: стоимость, спавн юнита
.github/workflows/
  ios-build.yml        — CI: Godot → Xcode → .ipa
```

## Дорожная карта

- [x] Каркас проекта + iOS CI
- [ ] Арена: поле, река, мосты, башни (3D low-poly, стилизованная графика)
- [ ] Эликсир (0–10, регенерация), 4 карты в руке, колода из 8
- [ ] Юниты: Knight, Archers, Giant, Musketeer, Mini P.E.K.K.A, Bomber, Skeletons, Baby Dragon
- [ ] ИИ бота (противник играет сам)
- [ ] Таймер 3 мин + овертайм, победа/поражение, сундуки
- [ ] Эффекты: частицы, тряска камеры, звуки
- [ ] Мультиплеер (сервер на Godot + WebSocket / Nakama)
- [ ] Публикация в TestFlight / App Store

## Честно про графику

Fortnite/Valorant — это AAA-команды. Наша цель — **стиль Brawl Stars**: яркие цвета,
low-poly модели, мягкие тени, частицы. Это реально и выглядит дорого на телефоне.
