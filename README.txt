Гнёздово · прототип
Открыть game/project.godot в Godot 4.7.2, запустить F6 из world.tscn или F5.
Android ARM64 · установить шаблоны экспорта 4.7.2, указать Android SDK и JDK в настройках редактора. Проект → Экспорт → Android → Экспорт проекта (отладка).
ПК · WASD, мышь, Shift — бег, E — сесть/выйти после остановки, C — камера, F — фары, пробел — тормоз, Q — качество.
Телефон · слева движение/руль и газ, справа обзор. Потянуть назад для торможения и заднего хода.
Карта game/map.json и маска land.png © OpenStreetMap contributors, ODbL 1.0 https://www.openstreetmap.org/copyright
Координаты в метрах от центра Минской, 13. X на восток, Z на юг. Красная граница перенесена приблизительно. Признаки approximate и estimated перечисляют оценки. Панорамы Яндекс Карт использованы для визуальной сверки. Изображения карт не включены.
Повторная генерация из корня проекта, Python с Pillow, NumPy, Shapely 2. URL выгрузки указан в tools/map.py.
python tools/map.py extract.osm
python tools/art.py
Движок Godot · https://godotengine.org/license/
2.0 · Q меняет Low, Medium, High, Ultra, Cinematic. T меняет освещение и погоду. Auto включает смену суток. B — размытие, G — зерно. На смартфоне доступны экранные кнопки.
Проверка из корня проекта
godot --path game --headless --fixed-fps 60 --script ../tools/smoke.gd
mkdir -p shots
godot --path game --resolution 1152x648 --fixed-fps 60 --script ../tools/angles.gd
Ракурсы в angles.gd заданы по координатам и направлениям панорам. Угол обзора, высота камеры и мелкие объекты оценочные. В контрольных ракурсах скрыты транспорт игрока и фоновые персонажи.
Материалы CC0 Poly Haven https://polyhaven.com/ · asphalt_02, grass_path_2, brown_brick_02, overcast_soil_puresky. Повторная загрузка через python tools/textures.py. Атлас износа через python tools/district.py после map.py. Номер ячейки атласа равен индексу здания в map.json.
Для повторной генерации карты поместить в refs/dem.tif файл https://copernicus-dem-30m.s3.amazonaws.com/Copernicus_DSM_COG_10_N54_00_E031_00_DEM/Copernicus_DSM_COG_10_N54_00_E031_00_DEM.tif
Contains modified Copernicus DEM data (2021). © DLR e.V. 2010-2014 and © Airbus Defence and Space GmbH 2014-2018 provided under COPERNICUS by the European Union and ESA, all rights reserved.
Сверка с панорамами (objects.csv связывает ориентиры и модели)
Геометрия · исправлены скаты кровли и оконные оси №13. Высоты и рельеф приблизительны.
Цвет · различаются торец и продольная кладка №13, светлая штукатурка 13А. Фактура общая по материалу.
Детали · добавлены антенны, дымоходы, козырёк №15. Обратные стороны не проверены.
Надписи · часть вывесок воспроизведена по читаемым фрагментам. Шрифты условные.
Дороги · скорректированы проезд и тропа между 13 и 13А. Ямы и ширина полос оценочные.
Зелень · освобождена стоянка у 9А. Форма крон и второстепенные посадки условные.
Предметы · добавлены контейнеры, люк, опоры и грузовик. Расстояния оценены визуально.
Атмосфера · пасмурный HDR-свет отличается от солнечных панорам. Отражения основаны на окружении.

Vegetation cards rendered in Blender from Poly Haven shrub_01, grass_medium_01, tree_small_02 (CC0), https://polyhaven.com/a/tree_small_02
2.0.0 · Сверка 15 позиций, 22 направления в game/district_notes.json. Порядок координат lon, lat. Пустые значения не проверены. Измерения и положение припаркованных машин приблизительные. Рельеф обновлён в версии 2.1.
Кадры — создать nextgen и запустить godot --path game --rendering-method mobile --resolution 960x540 --fixed-fps 60 -s ../tools/check.gd -- 7
Сборка из game — mkdir -p build && godot --headless --path . --export-debug "Android" build/gnezdovo-debug.apk
Исходные ассеты включены. Восстановление модели — blender -b -P tools/samara.py из корня архива. Текстуры — python tools/finish.py. Растения — tools/plants.py, затем blender -b -P tools/plant_cards.py.
2.1.0 · Карта высот game/relief.raw, знаковые 16 бит little endian, миллиметры, шаг 1 м, строки с севера на юг. Начало и средняя отметка в game/relief.json. Источник Copernicus GLO-30, N54 E031. Метровая сетка получена интерполяцией. Высоты крыш и крон частично отфильтрованы. Бордюры, уклоны, сток, просадки и урез воды оценочные.
Для пересчёта — python tools/relief.py из корня с refs/dem.tif, numpy, scipy и Pillow. Порядок зданий должен совпадать с map.json. Водоёмы tools/hydro.json © OpenStreetMap contributors, ODbL 1.0. Справочный буфер за игровой границей.
Тесты — godot --headless --path game --fixed-fps 60 -s ../tools/terrain_test.gd и отдельно ../tools/drive_relief.gd. Для контрольной съёмки использовать этап 8 в tools/check.gd.
