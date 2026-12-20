# От исходной строки до таблицы

Вариант 16 описывает магазин плавательных принадлежностей. В публичной копии имена и логины клиентов заменены условными обозначениями в users.csv и orders.csv. Имена XLSX в таблице относятся к примеру из методических рекомендаций. Индивидуальный комплект содержит уже подготовленные CSV.

| Книга образца | Файл варианта | Строки с данными | Промежуточная таблица | Назначение |
|---|---|---|---|---|
| Products_import.xlsx | products.csv | 2–6 | stg_products | category, subcategory, manufacturer, product |
| Sizes_import.xlsx | sizes.csv | 2–3 | stg_sizes | size |
| Stock_Items_import.xlsx | stock.csv | 2–11 | stg_stock | stock_item |
| Users_import.xlsx | users.csv | 2–3 | stg_users | app_role, customer |
| Orders_import.xlsx | orders.csv | 2 | stg_orders | sales_order, order_line |

Заголовок занимает первую строку. Номер source_row обозначает порядковый номер записи с учётом заголовка. Перенос внутри кавычек не увеличивает этот номер. Имя source_file и номер создаёт MariaDB. При импорте файлы не редактируются.

## Правила сопоставления

- В products.csv поля category, subcategory и manufacturer дают названия справочников. Подкатегория ищется в пределах категории. Поля name, image_path, description, composition и price переходят в одноимённые поля product. Пустой путь допустим. Цена становится DECIMAL(12,2).
- В sizes.csv поле label сохраняет текст и знак «–» в обеих маркировках.
- В stock.csv по name и manufacturer находится product_id, по size — size_id. Поле available задаёт остаток этой пары. В строке 11 у резервной модели размера 40–41 остаток равен нулю. Позиция остаётся в каталоге.
- В users.csv поля last_name, first_name, patronymic и login переходят в customer. Поле role определяет app_role.name и через него customer.role_id. Исходное поле отчества в демонстрационной книге подписано «Отчетсво».
- В orders.csv поля order_id и ordered_at задают номер и дату заказа. Поле full_name должно совпасть с ФИО ровно одного клиента. Поля category, name, manufacturer и size определяют позицию. В order_line попадают quantity и unit_price. Строки одного заказа должны указывать одного клиента и одну дату.
- В context.json поле subject задаёт тему, rows — число записей пяти файлов, historical_order_total — сумму покупок. Сумма остатков вычисляется отдельно из stock.csv.

## Пример сверки

Строка 2 orders.csv содержит заказ № 1 от 01.09.2026 в 10:00. Покупатель с логином demo01 найден в строке 2 users.csv. «Ласты короткие» из строки 2 products.csv и маркировка 38–39 из строки 2 sizes.csv определяют строку 2 stock.csv. В заказе одна единица по 116,00. История не списывает товар повторно, так как stock.csv уже содержит готовые остатки.

Пять файлов содержат 20 записей. Сумма available равна 19, сумма quantity × unit_price равна 116,00. Исправления нужны только в контрольном опыте. Его исходные отклонения сохранены в checks/rejections-before.csv.
