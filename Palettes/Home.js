// Presentation-only localization for AutoCAD 2027 for Mac. This script runs
// in a separate WebKit content world, in the local AppHome main frame only.
(() => {
  'use strict';
  if (location.protocol !== 'file:' ||
      !location.pathname.endsWith('/Resources/Support/ApplicationHome/index.html') ||
      document.title.indexOf('AutoCAD AppHome 27.612.1') !== 0) return false;
  if (globalThis.acruHome2027) return true;
  const labels = new Map(Object.entries({
    'Open...':'Открыть…', 'Open…':'Открыть…', 'Open':'Открыть', 'New':'Создать',
    'New drawing':'Новый чертёж', 'Open files...':'Открыть файлы…',
    'Open a sheet set...':'Открыть подшивку…', 'Explore sample drawings...':'Примеры чертежей…',
    'TEMPLATES':'ШАБЛОНЫ', 'Browse templates...':'Обзор шаблонов…',
    'Get more templates online...':'Другие шаблоны в интернете…',
    'SHEET SETS':'ПОДШИВКИ', 'Create sheet set...':'Создать подшивку…',
    'Recent':'Последние', 'Learning':'Обучение', 'Learning & Insights':'Обучение и аналитика',
    "What's new":'Новые возможности', 'Announcements':'Объявления',
    'Online help':'Онлайн-справка', 'Community forum':'Форум сообщества',
    'Customer support':'Служба поддержки', 'AutoCAD mobile app':'Мобильный AutoCAD',
    'AutoCAD web app':'Веб-версия AutoCAD', 'Connect':'Подключение',
    'Help us improve our products':'Помогите улучшить AutoCAD',
    'Send feedback':'Отправить отзыв', 'Give feedback':'Оставить отзыв',
    'There is nothing here yet.':'Здесь пока ничего нет.',
    'To get started, create or open a document.':'Чтобы начать работу, создайте или откройте чертёж.',
    'Search for recent files':'Поиск последних файлов', 'Search':'Поиск',
    'No results found':'Ничего не найдено', 'Filter':'Фильтр', 'Filters':'Фильтры',
    'Clear filters':'Сбросить фильтры', 'Clear search':'Очистить поиск', 'Sort by':'Сортировка',
    'list':'Список', 'grid':'Плитки', 'List':'Список', 'Grid':'Плитки',
    'List view':'Список', 'Grid view':'Плитки', 'Thumbnail view':'Эскизы',
    'Name':'Имя', 'File name':'Имя файла', 'File Type':'Тип файла', 'File type':'Тип файла',
    'Location':'Расположение', 'Size':'Размер', 'Pinned':'Закреплённые', 'Owner':'Владелец',
    'Last opened':'Последнее открытие', 'Last Opened':'Последнее открытие',
    'Date modified':'Дата изменения', 'Date Modified':'Дата изменения',
    'MODIFIED DATE':'ДАТА ИЗМЕНЕНИЯ', 'All':'Все', 'Today':'Сегодня',
    'Last 7 Days':'За неделю','Last 30 Days':'За 30 дней','Last 90 Days':'За 90 дней',
    'Pin':'Закрепить', 'Unpin':'Открепить','Remove from list':'Убрать из списка',
    'Remove from Recent':'Убрать из последних','Open file location':'Показать в Finder',
    'Copy path':'Скопировать путь', 'Close':'Закрыть', 'Cancel':'Отмена', 'Apply':'Применить',
    'Videos':'Видеоуроки', 'Tips':'Советы', 'Learn about':'Знакомство',
    'Online Resources':'Интернет-ресурсы', 'Online resources':'Интернет-ресурсы',
    'Learning Resources':'Учебные материалы', 'Open in browser':'Открыть в браузере',
    'More information...':'Подробнее…',
    'Tour the User Interface':'Обзор интерфейса',
    'Use Gestures to Navigate a Drawing':'Навигация по чертежу жестами',
    'Create 2D Objects':'Создание 2D-объектов',
    'Modify 2D Objects':'Редактирование 2D-объектов',
    'Create Text and Dimensions':'Текст и размеры',
    'Print a Drawing Layout':'Печать листа',
    'Convert 2D Objects to 3D Objects':'Из 2D в 3D',
    'Create and Modify Meshes':'Создание и редактирование сетей',
    "The Hitchhiker's Guide to AutoCAD for Mac":'Краткое руководство по AutoCAD для Mac',
    'Online training offers for Autodesk customers.':'Онлайн-курсы для пользователей Autodesk.',
    'This guide introduces you to the essential commands that you need to create 2D drawings.':'Основные команды для создания плоских чертежей.',
    'View a demo of the basic tools in the user interface.':'Где найти основные инструменты AutoCAD и как ими пользоваться.',
    'This video provides a brief overview of using gestures with the track pad or Magic Mouse.':'Как перемещаться по чертежу с помощью трекпада или Magic Mouse.',
    'Learn how to create and organize 2D objects using layers, basic drawing tools, ortho, and object snap.':'Слои, инструменты рисования, режим «Орто» и объектные привязки.',
    'Learn how to select and modify 2D objects using window selection, erase, zoom, and copy.':'Выбор рамкой, удаление, зумирование и копирование объектов.',
    'Learn how to create text and dimensions and change their appearance using styles.':'Создание текста и размеров, настройка их стилей.',
    'Learn how to create a layout, scale views, and print a drawing.':'Создание листа, настройка масштаба видов и печать чертежа.',
    'Learn how to take 2D drawing designs and ideas and turn them into 3D objects.':'Как превратить плоский чертёж в объёмную модель.',
    'Learn how to create and modify mesh objects.':'Как создавать и изменять объекты-сети.',
    'Previous':'Назад', 'Next':'Далее', 'Refresh':'Обновить','Reload':'Перезагрузить',
    'Unable to access content':'Не удалось загрузить материалы',
    'You are offline, or the requested content is currently unavailable.':'Проверьте подключение к интернету или попробуйте позже.'
  }));
  const regions = [
    '[data-testid="ApplicationHome.LeftContainer"]', '[data-testid="ApplicationHome.RightContainer"]',
    '[data-testid="Content.HeaderContainer"]', '[data-testid="ContentHeader.HeaderContainer"]',
    '[data-testid="feedback-container"]', '[data-testid="stateIllustrationMain"]',
    '[data-testid="stateIllustrationSecondary"]', '[data-testid="empty-view"]',
    '[data-testid="LearningContent.MainContainer"]','[data-testid="styled-learning-page"]',
    '[data-testid="ErrorPage.ErrorPageContainer"]', '[data-testid="actionMenuOption"]',
    '[data-testid="section-title-container"]', '[data-testid="online-resources-container"]',
    '[role="menuitem"]', '[role="columnheader"]','[role="heading"]',
    'h2','h3','h4','th','[role="tooltip"]','[role="menu"]'
  ].join(',');
  const skip = 'input,textarea,script,style,pre,code,[contenteditable="true"],[role="gridcell"],[role="cell"],td,[data-testid="user-email-container"]';
  function paint() {
    if (!document.body) return;
    for (const element of document.querySelectorAll(regions)) {
      if (element.closest(skip) || element.parentElement?.closest(regions)) continue;
      const nodes = document.createTreeWalker(element, NodeFilter.SHOW_TEXT);
      let node;
      while ((node=nodes.nextNode())) {
        const parent=node.parentElement;
        if(!parent || parent.closest(skip)) continue;
        const key=node.data.trim();
        let ru=labels.get(key);
        if (!ru && parent.closest('[data-testid="user-info-container"]') && /^Welcome .+!$/.test(key))
          ru='Добро пожаловать, '+key.slice(8);
        if(ru && key!==ru)node.data=node.data.replace(key,()=>ru);
      }
    }
    for (const el of document.querySelectorAll('input[placeholder],button,[role="button"],[role="menuitem"],[role="columnheader"],a[title]')) {
      for (const attr of ['placeholder','title','aria-label']) {
        const key=el.getAttribute(attr);
        const ru=labels.get(key);
        if(ru && key!==ru)el.setAttribute(attr,ru);
      }
    }
  }
  let pending=false;
  const observer=new MutationObserver(()=>{
    if (pending) return;
    pending=true;
    requestAnimationFrame(()=>{pending=false; paint();});
  });
  observer.observe(document.documentElement,{subtree:true,childList:true,characterData:true,
    attributes:true,attributeFilter:['placeholder','title','aria-label']});
  globalThis.acruHome2027=observer;
  paint();
  return true;
})();
