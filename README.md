# ЛР № 8. Модель C4 інформаційної системи залучення та використання обладнання

Дисципліна «Проєктування інформаційних систем», Лісов І.О., гр. ОІ-34.

Структура репозиторію:

- `workspace.dsl` – модель і подання мовою Structurizr DSL (джерело всіх діаграм);
- `workspace.json` – розташування елементів на діаграмах, збережене Structurizr local;
- `docs/architecture` – опис архітектури (розділ Documentation у Structurizr);
- `docs/adrs` – записи архітектурних рішень ADR-0001…ADR-0005 (розділ Decisions);
- `diagrams` – експортовані діаграми PNG (контекст, контейнери, компоненти, динамічна UC-08, розгортання).

Запуск Structurizr local (Docker):

```
docker run -it --rm -p 8080:8080 -v "$(pwd)":/usr/local/structurizr structurizr/structurizr local
```

Після запуску робочий простір доступний за адресою http://localhost:8080.
