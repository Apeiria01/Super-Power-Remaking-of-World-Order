INSERT OR IGNORE INTO Language_en_US (Tag, Text) VALUES
('TXT_KEY_PEDIA_EXTRA_SP_ICONFONT', 'Icon Font Gallery'),
('TXT_KEY_PEDIA_EXTRA_SP_ICONFONT_HELP', 'Every row of the IconFontMapping table, grouped by font atlas. Each entry shows the glyph exactly as the game draws it, followed by its icon name.');

INSERT OR IGNORE INTO Language_en_US (Tag, Text)
SELECT 'TXT_KEY_SP_ICONFONT_ATLAS_' || REPLACE(COALESCE(NULLIF(IconFontTexture, ''), 'UNNAMED'), ' ', '_'),
       'Atlas: ' || COALESCE(NULLIF(IconFontTexture, ''), '(default)')
FROM IconFontMapping
GROUP BY IconFontTexture
ORDER BY IconFontTexture;

INSERT OR IGNORE INTO Language_en_US (Tag, Text)
SELECT 'TXT_KEY_SP_ICONFONT_ENTRY_' || m.IconName,
       '[' || m.IconName || '] ' || m.IconName
FROM IconFontMapping m
WHERE m.IconName IS NOT NULL AND m.IconName <> ''
  AND m.rowid = (SELECT MAX(w.rowid) FROM IconFontMapping w WHERE w.IconName = m.IconName)
ORDER BY m.IconName;

INSERT OR IGNORE INTO Language_en_US (Tag, Text)
SELECT 'TXT_KEY_SP_ICONFONT_ENTRY_' || m.IconName || '_HELP',
       'Icon: ' || m.IconName ||
       '[NEWLINE]Atlas: ' || COALESCE(NULLIF(m.IconFontTexture, ''), '(default)') ||
       '[NEWLINE]Mapping: ' || COALESCE(CAST(m.IconMapping AS TEXT), '?')
FROM IconFontMapping m
WHERE m.IconName IS NOT NULL AND m.IconName <> ''
  AND m.rowid = (SELECT MAX(w.rowid) FROM IconFontMapping w WHERE w.IconName = m.IconName)
ORDER BY m.IconName;

INSERT OR IGNORE INTO Language_zh_Hant_HK (Tag, Text) VALUES
('TXT_KEY_PEDIA_EXTRA_SP_ICONFONT', '字體圖示總覽'),
('TXT_KEY_PEDIA_EXTRA_SP_ICONFONT_HELP', 'IconFontMapping 表中的全部字形，依字體圖集分組。每條先顯示遊戲內的實際繪製效果，再顯示圖示名稱。');

INSERT OR IGNORE INTO Language_zh_Hant_HK (Tag, Text)
SELECT 'TXT_KEY_SP_ICONFONT_ATLAS_' || REPLACE(COALESCE(NULLIF(IconFontTexture, ''), 'UNNAMED'), ' ', '_'),
       '圖集：' || COALESCE(NULLIF(IconFontTexture, ''), '（預設）')
FROM IconFontMapping
GROUP BY IconFontTexture
ORDER BY IconFontTexture;

INSERT OR IGNORE INTO Language_zh_Hant_HK (Tag, Text)
SELECT 'TXT_KEY_SP_ICONFONT_ENTRY_' || m.IconName,
       '[' || m.IconName || '] ' || m.IconName
FROM IconFontMapping m
WHERE m.IconName IS NOT NULL AND m.IconName <> ''
  AND m.rowid = (SELECT MAX(w.rowid) FROM IconFontMapping w WHERE w.IconName = m.IconName)
ORDER BY m.IconName;

INSERT OR IGNORE INTO Language_zh_Hant_HK (Tag, Text)
SELECT 'TXT_KEY_SP_ICONFONT_ENTRY_' || m.IconName || '_HELP',
       '圖示：' || m.IconName ||
       '[NEWLINE]圖集：' || COALESCE(NULLIF(m.IconFontTexture, ''), '（預設）') ||
       '[NEWLINE]映射號：' || COALESCE(CAST(m.IconMapping AS TEXT), '?')
FROM IconFontMapping m
WHERE m.IconName IS NOT NULL AND m.IconName <> ''
  AND m.rowid = (SELECT MAX(w.rowid) FROM IconFontMapping w WHERE w.IconName = m.IconName)
ORDER BY m.IconName;

INSERT INTO CategoryExtras (Type, Description, Help, IconAtlas, PortraitIndex)
VALUES ('CATEGORY_EXTRA_SP_ICONFONT',
        'TXT_KEY_PEDIA_EXTRA_SP_ICONFONT',
        'TXT_KEY_PEDIA_EXTRA_SP_ICONFONT_HELP',
        'TECH_ATLAS_1', 48);

INSERT INTO CategoryExtras_Classes (CategoryExtraType, Type, Description)
SELECT 'CATEGORY_EXTRA_SP_ICONFONT',
       'CLASS_SP_ICONFONT_' || REPLACE(COALESCE(NULLIF(IconFontTexture, ''), 'UNNAMED'), ' ', '_'),
       'TXT_KEY_SP_ICONFONT_ATLAS_' || REPLACE(COALESCE(NULLIF(IconFontTexture, ''), 'UNNAMED'), ' ', '_')
FROM IconFontMapping
GROUP BY IconFontTexture
ORDER BY IconFontTexture;

INSERT INTO CategoryExtras_Items (CategoryExtraClassType, Type, Description, Help)
SELECT 'CLASS_SP_ICONFONT_' || REPLACE(COALESCE(NULLIF(m.IconFontTexture, ''), 'UNNAMED'), ' ', '_'),
       'ITEM_SP_ICON_' || m.IconName,
       'TXT_KEY_SP_ICONFONT_ENTRY_' || m.IconName,
       'TXT_KEY_SP_ICONFONT_ENTRY_' || m.IconName || '_HELP'
FROM IconFontMapping m
WHERE m.IconName IS NOT NULL AND m.IconName <> ''
  AND m.rowid = (SELECT MAX(w.rowid) FROM IconFontMapping w WHERE w.IconName = m.IconName)
ORDER BY m.IconName;

INSERT OR IGNORE INTO Language_zh_CN (Tag, Text) VALUES
('TXT_KEY_PEDIA_EXTRA_SP_ICONFONT', '字体图标总览'),
('TXT_KEY_PEDIA_EXTRA_SP_ICONFONT_HELP', 'IconFontMapping 表中的全部字形，按字体图集分组。每条先显示游戏内的实际绘制效果，再显示图标名。');

INSERT OR IGNORE INTO Language_zh_CN (Tag, Text)
SELECT 'TXT_KEY_SP_ICONFONT_ATLAS_' || REPLACE(COALESCE(NULLIF(IconFontTexture, ''), 'UNNAMED'), ' ', '_'),
       '图集：' || COALESCE(NULLIF(IconFontTexture, ''), '（默认）')
FROM IconFontMapping
GROUP BY IconFontTexture
ORDER BY IconFontTexture;

INSERT OR IGNORE INTO Language_zh_CN (Tag, Text)
SELECT 'TXT_KEY_SP_ICONFONT_ENTRY_' || m.IconName,
       '[' || m.IconName || '] ' || m.IconName
FROM IconFontMapping m
WHERE m.IconName IS NOT NULL AND m.IconName <> ''
  AND m.rowid = (SELECT MAX(w.rowid) FROM IconFontMapping w WHERE w.IconName = m.IconName)
ORDER BY m.IconName;

INSERT OR IGNORE INTO Language_zh_CN (Tag, Text)
SELECT 'TXT_KEY_SP_ICONFONT_ENTRY_' || m.IconName || '_HELP',
       '图标：' || m.IconName ||
       '[NEWLINE]图集：' || COALESCE(NULLIF(m.IconFontTexture, ''), '（默认）') ||
       '[NEWLINE]映射号：' || COALESCE(CAST(m.IconMapping AS TEXT), '?')
FROM IconFontMapping m
WHERE m.IconName IS NOT NULL AND m.IconName <> ''
  AND m.rowid = (SELECT MAX(w.rowid) FROM IconFontMapping w WHERE w.IconName = m.IconName)
ORDER BY m.IconName;
