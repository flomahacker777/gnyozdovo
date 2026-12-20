# Гнёздово 2.2.0

[Скачать APK для ARM64](https://github.com/flomahacker777/gnyozdovo/releases/download/v2.2.0/Gnezdovo-2.2.0-arm64.apk) · [Релиз](https://github.com/flomahacker777/gnyozdovo/releases/tag/v2.2.0) · [Состояние и ограничения](PROJECT_STATE.md)

Этап 1 охватывает географический каркас. Установка требует Android 7.0 или новее с поддержкой Vulkan. У версии 2.1.0 другой сертификат. Удаление прежнего приложения сотрёт его локальные данные. Для обновлений 2.2.0 сохраняйте тот же ключ подписи.

Слева движение, газ и руль, справа обзор. Для торможения потяните стик назад. Остановитесь для выхода из машины. На ПК используйте WASD, мышь, E для посадки и выхода, C для камеры, F для фар, Q для качества.

Открыть game/project.godot в Godot 4.7.2. Модель «Микея» уже включена. Для проверки геометрии запустите python tools/audit_district.py с Shapely 2. Для тестов Godot из корня проекта используйте следующие команды.

```sh
godot --headless --path game --import
for t in smoke terrain_test drive_relief; do
  godot --headless --path game --fixed-fps 60 --script "../tools/$t.gd"
done
mkdir -p shots
godot --path game --script ../tools/frames.gd
```

Android требует шаблонов экспорта 4.7.2, JDK и SDK Android. Пресет Android выдаёт неподписанный APK. Соберите его командой godot --headless --path game --export-release Android /absolute/path/game.apk, выровняйте zipalign -P 16 и подпишите apksigner вне репозитория.

Картография © [OpenStreetMap contributors](https://www.openstreetmap.org/copyright), ODbL 1.0. База и правки в game/district предоставлены на тех же условиях. [Панорамы и карточка магазина](https://yandex.ru/maps/org/128342777727/) использованы для визуальной сверки. Дополнительная сверка по спутниковому слою Esri World Imagery. Снимки в игру и Git не включены. Собственный фасад сгенерирован в Blender, атлас окон и витрин создан с помощью генератора изображений. Материалы [Poly Haven](https://polyhaven.com/), включая brick_wall_09 и concrete_wall_007, CC0. [Godot](https://godotengine.org/license/).

Contains modified Copernicus DEM data (2021). © DLR e.V. 2010-2014 and © Airbus Defence and Space GmbH 2014-2018 provided under COPERNICUS by the European Union and ESA, all rights reserved.
