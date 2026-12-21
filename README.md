# AlbumFinder — Пошук музичних альбомів (варіант 19)

iOS-застосунок на SwiftUI: пошук виконавця → список його альбомів → детальний екран
з обкладинкою та треками. Дані з Last.fm API (`artist.gettopalbums`, `album.getinfo`).

## Що де лежить

| Вимога варіанту | Файл |
|---|---|
| 1. SwiftUI (View) | `AlbumFinder/Views/SearchView.swift`, `AlbumDetailView.swift`, `FavoritesView.swift` |
| 2. Swift (Model), вкладені об'єкти й масиви | `AlbumFinder/Models/LastFMModels.swift` |
| 3. MVVM (ViewModel) | `AlbumFinder/ViewModels/MusicViewModel.swift` |
| 4. Networking, обробка помилок | `AlbumFinder/Services/LastFMService.swift` |
| 5. Локальне збереження «Улюблених» | `AlbumFinder/Services/FavoritesStore.swift` |
| 6. Системні ресурси (збереження у Фото) | `AlbumFinder/Services/PhotoSaver.swift` |
| Тести розбору JSON | `AlbumFinderTests/LastFMDecodingTests.swift` |

## Як зібрати й запустити без Mac

### 1. Ключ Last.fm API
Зареєструйтесь на last.fm і створіть API-акаунт на сторінці
https://www.last.fm/api/account/create (назва застосунку — будь-яка, callback можна не вказувати).
Скопіюйте **API key**.

### 2. Репозиторій на GitHub
1. Створіть **публічний** репозиторій (для публічних репозиторіїв збірка на macOS безкоштовна).
2. **Add file → Upload files** → перетягніть усі файли й папки з цього архіву
   (разом із папкою `.github`) → **Commit changes**.
   Гілка має називатися `main`.

### 3. Секрет із ключем
**Settings → Secrets and variables → Actions → New repository secret**
- Name: `LASTFM_API_KEY`
- Secret: ваш API key

### 4. Збірка
Вкладка **Actions** → **Build for iOS Simulator** → **Run workflow**.
Через 5–10 хвилин з'явиться зелена позначка. Відкрийте запуск і внизу, в розділі
**Artifacts**, завантажте `AlbumFinder-simulator`. Розпакуйте — всередині буде `AlbumFinder.zip`
(його **не розпаковуйте**, саме він потрібен для Appetize).

Якщо збірка червона — відкрийте крок із помилкою, скопіюйте текст і надішліть мені.

### 5. Запуск у браузері (Appetize.io)
Зареєструйтесь на appetize.io → **Upload** → виберіть `AlbumFinder.zip` → платформа iOS.
Відкриється симулятор iPhone у браузері з вашим застосунком.
Безкоштовний тариф має обмеження на хвилини, тому записуйте кожен сценарій окремим коротким сеансом.

### 6. Запис GIF
Встановіть ScreenToGif (безкоштовно, Windows) → **Recorder** → наведіть рамку на симулятор → запис.
Сценарії для запису:
1. Пошук виконавця і список альбомів.
2. Відкриття альбому: обкладинка, треки, опис.
3. Додавання в «Улюблені» (сердечко) і вкладка «Улюблені».
4. Збереження обкладинки у Фото (з запитом дозволу).
5. Помилка: пошук неіснуючого виконавця.

## Якщо з'явиться доступ до Mac
```
brew install xcodegen
xcodegen generate
open AlbumFinder.xcodeproj
```
У налаштуваннях збірки таргета задайте `LASTFM_API_KEY` = ваш ключ і запустіть (⌘R).
