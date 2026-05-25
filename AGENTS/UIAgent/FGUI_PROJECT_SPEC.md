# FGUI 项目级规范（SpeedRacing 项目专属）

> 本文档是 **SpeedRacing 项目** 的 FGUI XML 生成约定，补充 [FGUI_XML_SPEC.md](./FGUI_XML_SPEC.md)（通用 FGUI 语法规范）。生成代码时两份文档应同时遵守。

---

## 1. 项目公共共享包

项目中已存在 **2 个公共共享包** 供跨包引用，生成新包时必须优先复用：

| 包 ID | 目录 | 级别 | 用途 |
|-------|------|:---:|------|
| `9leh0eyf` | `Basics/` | **T0 核心** | 按钮、遮罩、字体、头像框、Toast、Empty、礼物icon、通用特效 |
| `m5a8o34e` | `RankPub/` | **T1 排行** | 排行榜条目组件、结算提示、宝箱、名次图标、进度条 |

**规则**：
- **禁止**在新包中重复创建 Basics 已有的通用组件（Button、Label、ComboBox、遮罩、Empty 等）
- 引用方式：`<component src="[hash_id]" fileName="[组件名].xml" pkg="9leh0eyf"/>`
- 字体必须从 Basics 引用：`font="ui://9leh0eyf[FONT_ID]"`

### 常用组件 ID 速查

| 用途 | 包 | 组件名 | 引用示例 |
|------|-----|--------|---------|
| 普通按钮 | Basics | `Button_Auto_ImageText.xml` | `<component src="i8qh23" fileName="Button_Auto_ImageText.xml" pkg="9leh0eyf">` |
| 空按钮（透明） | Basics | `Button_Empty.xml` | `<component src="qkf31l" fileName="Button_Empty.xml" pkg="9leh0eyf">` |
| 空占位 | Basics | `Empty.xml` | `<component src="f8qh3k" fileName="Empty.xml" pkg="9leh0eyf">` |
| 排行榜条目 | RankPub | `ScoreRankingItem.xml` | `<component src="..." fileName="ScoreRankingItem.xml" pkg="m5a8o34e">` |

> 具体 hash ID 以 `assets/Basics/package.xml` 和 `assets/RankPub/package.xml` 当前注册为准。

---

## 2. Package.xml 资源 ID 规范

### 2.1 核心规则

**所有资源类型（image/component/font/sound/misc/spine/movieclip）的 `id` 属性均使用 4~8 位小写字母+数字的 hash 字符串。**

| 规则 | 说明 |
|------|------|
| **所有资源 ID 都是 hash** | `jsve3` `uy4mh` `fae2xa` `pt6e1a6` `o52fpl` |
| **`packageDescription id` 也是 hash** | 8 位（如 `9leh0eyf` `e47p70yq` `p8g1h38a`） |
| **语义信息在 `name` 属性** | `name="当前粉丝团用户.png"` — ID 无语义 |
| **唯一例外：`<folder id>`** | 可用路径字符串（如 `/images/进度条/`），但 `<folder>` 本身可选 |
| **禁止语义化 ID** | 严禁 `main` `bg1` `rankitem` `img001` `btn_icon` 等 |

> AI 生成时用随机 4~8 位小写字母+数字生成 hash 风格 ID，同包内不重复即可。

### 2.2 元素 ID 后缀规则

displayList 中的元素 ID 格式为 `n序号_组件GProKey`：

- 序号从 `0` 起，同一组件内递增
- 后缀 = 该组件的 `package.xml` 中 `<component id>` 值，去掉末尾连续纯数字部分
- `id="t8cp0"` → 后缀 `t8cp` → `n0_t8cp`
- `id="sxmkil"` → 末尾非数字 → 后缀 `sxmkil` → `n0_sxmkil`
- `id="uy4m19"` → 后缀 `uy4m` → `n0_uy4m`

---

## 3. exported 属性规则

`exported="true"` 控制资源是否可被其他包通过 `ui://` URI 引用。

| 资源类型 | 规则 | 说明 |
|----------|------|------|
| **Main.xml** | 🔴 必导出 | 包的主入口 |
| **子组件（非 Main）** | ❌ 默认不导出 | 除非是 Basics/RankPub 中的共享组件 |
| **ComboBox_\*\_item / \_popup** | ❌ 禁止导出 | 仅供同包内部使用 |
| **列表 Item Renderer** | ❌ 禁止导出 | 仅供同包 `<list defaultItem="...">` 使用 |
| **普通 image** | ❌ 禁止导出 | 本包专用背景、装饰图不导出 |
| **跨包共享 image** | ⚪ 可导出 | 仅 Basics/RankPub 中的礼物 icon、按钮 icon、通用 mask |
| **TTF 字体** | 🔴 必导出 | 全在 Basics 中管理 |
| **Sound 音效** | 🔴 必导出 | |
| **Spine 动画** | 🔴 必导出 | |
| **MovieClip (JTA)** | ❌ 默认不导出 | |
| **Misc (atlas)** | ❌ 禁止导出 | |

> "跨包复用即导出，本包专用即沉默。"

---

## 4. 项目约定速查

### 4.1 禁止事项

| 禁止项 | 原因 |
|--------|------|
| 在新包中创建 Button/Label/ComboBox 等通用组件 | Basics 已有，重复创建增加维护成本 |
| 生成语义化资源 ID（`main` `bg1` 等） | FGUI 编辑器使用 hash ID |
| 给普通 image 加 `exported="true"` | 污染跨包引用命名空间 |
| 跨包引用不带 `pkg` 属性 | 同包才省略 `pkg` |
| 注册 `asset_manifest.json` 为资源 | FGUI 编辑器自动管理，AI 无需操作 |

### 4.2 `package.xml` 模板

```xml
<?xml version="1.0" encoding="utf-8"?>
<packageDescription id="[PKG_ID]">
  <resources>
    <image id="[IMG_ID]" name="[文件名].png" path="/images/"/>
    <component id="[COMP_ID]" name="[文件名].xml" path="/components/"/>
    <component id="[MAIN_HASH_ID]" name="Main.xml" path="/" exported="true"/>
  </resources>
  <publish name=""/>
</packageDescription>
```

- `[PKG_ID]` = 8 位 hash 字符串
- `[IMG_ID]` / `[COMP_ID]` / `[MAIN_HASH_ID]` = 4~8 位 hash 字符串
- 仅 `Main.xml` 加 `exported="true"`
- `asset_manifest.json` 等元数据 FGUI 可能自动添加，无需清除

---

## 5. 模板目录参考

`d/` 目录（包 ID = `r5c6rrz3`）提供默认组件参考实现：

| 文件 | 用途 |
|------|------|
| `Main.xml` | 所有元素类型完整示例 |
| `Button1.xml` | 按钮（`extention="Button"`） |
| `Label1.xml` | 标签（`extention="Label"`） |
| `ComboBox1.xml` + `_item.xml` + `_popup.xml` | 下拉框三件套 |
| `ProgressBar1.xml` | 进度条 |
| `Slider1.xml` + `_grip.xml` | 滑动条 |

---

## 6. 项目占位符参照表

| 占位符 | 含义 | 本项目值 |
|--------|------|---------|
| `[PROJECT_ASSETS_PATH]` | 项目 assets 目录 | `assets/` |
| `[BASICS_PKG_ID]` | Basics 公共包 ID | `9leh0eyf` |
| `[RANKPUB_PKG_ID]` | RankPub 公共包 ID | `m5a8o34e` |
| `[SCREEN_W],[SCREEN_H]` | 界面尺寸 | `1080,1920` |
| `[TEMPLATE_DIR]` | 模板目录 | `d/` |
| `[FONT_ID]` | 字体资源 ID（Basics 内） | `pt6e1a6`（优设标题黑） |
