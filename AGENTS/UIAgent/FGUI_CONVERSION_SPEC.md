# FGUI 蓝湖 Uniapp 转换规范

> 本文档定义从蓝湖导出的 **Uniapp（HTML + SCSS）** 到 **FGUI XML** 的转换规则。生成代码时需同时遵守 [FGUI_XML_SPEC.md](./FGUI_XML_SPEC.md) 和 [FGUI_PROJECT_SPEC.md](./FGUI_PROJECT_SPEC.md)。

---

## 1. 输入文件识别

蓝湖导出的 Uniapp 页面由以下文件组成：

| 文件 | 内容 |
|------|------|
| `*.html` | `<template>` 标签内为 ui-app 组件树（`<view>` `<image>` `<text>`） |
| `*.scss` | SCSS 样式，嵌套结构，通过 class 选择器匹配 HTML 节点 |
| `common.css` / `index.rpx.css` | 通用样式（`flex-col` `flex-row` `justify-between` 等），通过 `@import` 引入 |

### 🔴 依赖文件完整性校验（必做）

HTML 文件末尾的 `<style>` 标签内通过 `@import` 引入外部样式文件：

```html
<style>
@import './common.css';
@import './index.rpx.css';
</style>
```

> ⚠️ **蓝湖导出的 HTML 经常错误引用**：HTML 中写 `@import './X.css'` 但实际文件可能是 `X.scss`。不能仅按字面查找。

**校验算法（对每个 `@import` 依序执行）**：

```
@import "./X.css" → ① ./X.scss 存在? → ✅ 使用 X.scss（蓝湖真实源文件）
                 → ② ./X.css  存在? → ⚠️ 使用 X.css（警告：CSS 无嵌套/变量）
                 → ③ 都不存在     → 🛑 停止，向用户提问，列出缺失文件
```

| 场景 | 行为 |
|------|------|
| HTML 引用 `.css`，同目录存在 `.scss` | ✅ 使用 `.scss`（优先，因为蓝湖源文件结构更完整） |
| HTML 引用 `.css`，同目录存在 `.css` 但无 `.scss` | ⚠️ 使用 `.css`，**警告用户**：CSS 不含嵌套/变量/mixin，可能丢失布局精度 |
| HTML 引用 `.scss`，同目录存在 `.scss` | ✅ 直接使用 |
| 以上都不满足 | 🛑 **停止，向用户提问**："缺少文件 [清单]，请提供" |

> ⚠️ 缺失 flex 基类文件会导致 `flex-row` / `flex-col` / `justify-between` 等布局行为无法判定，直接影响坐标计算精度和 FGUI 节点映射。

---

## 2. 坐标转换（核心）

### 2.1 坐标计算规则

FGUI 使用**绝对坐标** `xy="x,y"`。蓝湖 SCSS 通过 CSS `margin` / `position: absolute` 定位，需逐层累加计算。

```
最终 xy = 祖先节点的累积 xy + 当前节点的 margin-left / margin-top
```

**计算步骤**：
1. 从页面根节点（`.page`）开始，`xy = (0, 0)`
2. 对每个子节点，累积其 `margin-left`（x 方向）和 `margin-top`（y 方向）
3. 如果节点同时有 `position: absolute` + `left`/`top`，以 `left`/`top` 替代累积 margin

> ⚠️ **蓝湖 SCSS 使用 px 单位**，FGUI 也使用像素坐标系，无需换算。

### 2.2 flex 布局展开

SCSS 中的 `flex-row` / `flex-col` 布局在 FGUI 中需要**逐个计算每个子节点的绝对位置**：

- `flex-row` → 子节点沿 x 轴排列，每个子节点的 x = 累积 margin-left
- `flex-col` → 子节点沿 y 轴排列，每个子节点的 y = 累积 margin-top
- `justify-between` → 两端对齐，需根据容器宽度和子节点总宽度计算间距
- `justify-center` → 居中，x = (容器宽 - 内容宽) / 2

### 2.3 示例

SCSS：
```scss
.block_1 {
  width: 814px;
  height: 211px;
  margin: 157px 0 0 155px;             // ← 累计 x+=155, y+=157
  .text_4 {
    margin: 164px 12px 0 146px;         // ← 相对 block_1 累计 x+=146, y+=164
  }
}
```

转换为 FGUI（block_1 的父节点 xy 假设为 (0,0)）：
```xml
<text id="nX_hhhh" name="text_4" xy="301,321" size="55,37" .../>
```

计算：`x = 0 + 155 + 146 = 301`, `y = 0 + 157 + 164 = 321`

---

## 3. HTML 标签 → FGUI 标签映射

### 3.1 映射总表

| Uniapp 标签 | FGUI 标签 | 条件 |
|-------------|-----------|------|
| `<view class="...">` | `<group>` | 作为容器，子元素通过 `group="id"` 归属 |
| `<view class="...">` | `<graph>` | 仅有 `background-color`，无 `background: url()` |
| `<view class="...">` | `<image>` | 有 `background: url()` 且无子元素 |
| `<view class="...">` | `<image>` + `<group>` | 有 `background: url()` 且有子元素（图片作底+group作容器） |
| `<image>` | `<image>` | 始终映射为 `<image>` |
| `<text>` | `<text>` | 始终映射为 `<text>` |

> 🔴 注意：FGUI `displayList` 必须扁平，`<group>` 必须自闭合！子元素通过 `group="父组ID"` 归属。详见 [FGUI_XML_SPEC.md S3](./FGUI_XML_SPEC.md)。

### 3.2 按钮识别

蓝湖导出中按钮通常表现为：
- 一个 `<view>` 包含背景图和文本（`<text>`）
- 或一个 `<view>` 仅有文本（`<text>`），背景由 SCSS 的 `background: url()` 提供

识别为按钮的条件：
- 名称含 `btn` / `button` / `wrapper`（按钮容器）
- 或者 class 对应的 SCSS 有明确的按钮背景图（圆形/圆角矩形底图 + 居中文字）

转换方式：
```xml
<component id="nX_hhhh" name="btn_xxx" src="[BTN_SRC]" fileName="Button1.xml" xy="x,y">
  <Button title="按钮文字" titleColor="#RRGGBB" titleFontSize="字号"/>
</component>
```

若对应 Basics 已有按钮（如 `Button_Auto_ImageText.xml`），直接引用：
```xml
<component id="nX_hhhh" name="btn_xxx" src="i8qh23" fileName="Button_Auto_ImageText.xml" pkg="9leh0eyf" xy="x,y">
  <Button title="按钮文字" titleColor="#RRGGBB" titleFontSize="字号"/>
</component>
```

### 3.3 列表（List）识别

识别条件：
- HTML 中有多个结构**相同**的兄弟节点（如 `block_5`, `block_13`, `block_16` 等重复区块）
- 每个区块的子节点结构一致（名称、尺寸相似）

转换方式：
1. 提取第一个重复区块作为 **列表子项模板**（单独 `.xml` 文件）
2. 父组件中使用 `<list>` 替换重复区块

```xml
<list id="nX_hhhh" name="lst_XXX" xy="x,y" size="w,h" layout="vt" 
      defaultItem="ui://[PKG_ID][ITEM_COMP_ID]" autoItemSize="true" autoClearItems="true"/>
```

---

## 4. SCSS 属性 → FGUI 属性映射

### 4.1 尺寸和位置

| SCSS | FGUI |
|------|------|
| `width: 1080px` | `size="1080,1920"`（与 height 组合） |
| `margin: top right bottom left` | 累积计算 → `xy="累计x,累计y"` |
| `position: absolute; left: X; top: Y` | 直接使用 `xy="X,Y"` |
| `position: relative` | 忽略（FGUI 无此概念） |

### 4.2 颜色和透明度

| SCSS | FGUI |
|------|------|
| `color: rgba(255,0,0,1)` | `color="#FF0000"` |
| `background-color: rgba(0,0,0,0.36)` | `<graph fillColor="#000000" alpha="0.36"/>` |
| `background-color: rgba(255,98,62,1)` | `<graph fillColor="#FF623E"/>` |
| `border: 2px solid rgba(255,255,255,1)` | `<graph lineSize="2" lineColor="#FFFFFF"/>` |
| `opacity` | `alpha="值"`（0-1） |

> 🔴 **FGUI 颜色仅支持 6 位 `#RRGGBB`**。`rgba()` 中的 alpha 分量需拆为独立 `alpha` 属性。

### 4.3 文本样式

| SCSS | FGUI |
|------|------|
| `font-size: 30px` | `fontSize="30"` |
| `font-family: XXX_Bold` | `bold="true"` |
| `font-weight: 700` | `bold="true"` |
| `text-align: center` | `align="center"` |
| `text-align: left` | `align="left"`（默认） |
| `white-space: nowrap` | `singleLine="true"` |
| `line-height` | 忽略（FGUI 不支持） |
| `text-shadow: 0px 2px 1px rgba(0,0,0,0.3)` | `shadowColor="#4D000000"` `shadowOffset="0,2"` |
| `-webkit-text-stroke: 4px rgba(17,14,13,1)` | `strokeColor="#110E0D"` `strokeSize="4"` |
| `overflow-wrap: break-word` | `autoSize="none"` |

**font-family 映射**（SpeedRacing 项目）：

| SCSS font-family | FGUI font 引用 |
|-----------------|----------------|
| `YouSheBiaoTiHei` | `ui://9leh0eyfpt6e1a6`（优设标题黑） |
| `HarmonyOS_Sans_SC*` | `ui://9leh0eyfqhcux3`（HarmonyOS Sans SC SDF） |
| `Anita--Semi-square` | `ui://9leh0eyfqhcux2`（Anita semi square SDF） |
| `Adobe Heiti Std R` | 默认字体（不设 `font`） |

> 字体均引用自 Basics 包（`9leh0eyf`）。`[BASICS_PKG_ID]` 实际值见 [FGUI_PROJECT_SPEC.md](./FGUI_PROJECT_SPEC.md) 第 6 章。

### 4.4 背景图片

| SCSS | FGUI |
|------|------|
| `background: url(https://...) 100% no-repeat` | `<image src="[IMG_ID]" fileName="[文件名].png"/>` + `package.xml` 注册 |
| `background-size: 100% 100%` | FGUI 默认拉伸，无需额外属性 |

> 🔴 蓝湖 URL 中的图片需下载到本地 `images/` 目录，并在 `package.xml` 中注册。

### 4.5 特殊属性

| SCSS | FGUI 处理 |
|------|----------|
| `box-shadow: 2px 2px 0px 0px rgba(87,0,0,0.5)` | 一层 `<graph>` 模拟，`lineSize="2"` + 偏移到 x+2, y+2 |
| `overflow: hidden` | FGUI `group` 无此属性，上层元素遮罩处理或忽略 |
| `transform` | 忽略（蓝湖导出的 Uniapp 极少使用） |

---

## 5. 层级顺序

### 5.1 图层命名规律

蓝湖 Uniapp 的 SCSS class 名反映图层关系：

| class 名 | 对应层级类型 |
|----------|------------|
| `.page` / `.section_X` | 最底层（全幅背景） |
| `.box_X` / `.group_X` | 中间层（容器/面板） |
| `.block_X` | 内容层（具体区块） |
| `.image-wrapper_X` / `.image_X` | 装饰图片 |
| `.text-wrapper_X` / `.text_X` / `.text-group_X` | 文本内容 |
| `.label_X` | 标签/图标 |

### 5.2 生成顺序

FGUI `displayList` 中元素顺序 = 渲染顺序（后绘制的在上层）。生成时按以下顺序排列：

1. **底图/背景**（`.page` → `.section_X` → `.box_X` 的背景图）
2. **面板背景**（`.group_X` 中的 `background: url()`）
3. **内容区块背景**（`.block_X` 的背景图）
4. **装饰图/图标**（`.image-wrapper_X` `.image_X` `.label_X` `.thumbnail_X`）
5. **矢量图形**（`<graph>` 矩形/圆角）
6. **文本**（`.text_X` `.text-group_X` `.text-wrapper_X` 内的 `<text>`）
7. **前景/按钮**（最后渲染，保证可点击）

> 💡 记忆口诀：**背景最前，文本居中，按钮最后。**

### 5.3 position: absolute 元素处理

SCSS 中 `position: absolute` 的元素**脱离文档流**，需特别注意：
- 它们可能覆盖在其他元素之上（FGUI 中靠后放置）
- 坐标直接用 `left`/`top`，不参与 margin 累加
- 通常用于标记图标（如 `.image_3`）、装饰光效（如 `.image_24`）

---

## 6. 文本内容处理

### 6.1 文本提取

从 `<text>内容</text>` 提取文本，设置 `text="内容"`。

### 6.2 空文本标记

空 `<text>` 节点：`text=""`，通常用于运行时赋值。

### 6.3 变量模板

如果文本含 `{xxx=默认值}` 格式，加 `vars="true"`：
```xml
<text ... text="{speed=8}km/h" vars="true"/>
```

### 6.4 多行文本

FGUI `<text>` 默认为多行，`singleLine="true"` 强制单行。对应：
- SCSS `white-space: nowrap` → `singleLine="true"`
- 省略号截断 → `autoSize="ellipsis"`

---

## 7. 完整转换流程

> 📎 详细七步流程（含自检项、产出清单）见 [FGUI_WORKFLOW.md](./FGUI_WORKFLOW.md)。以下为结合本转换规范的关键要点速查。

| 步骤 | 关键动作 | 本规范对应章节 |
|------|---------|:---:|
| 步骤 0 | 校验 `@import` 依赖（.scss 优先 .css） | §1 |
| 步骤 1 | 解析 SCSS → 绝对坐标 + 视觉属性 | §2 + §4 |
| 步骤 2 | 解析 HTML → 元素树 + 文本/图片 | §3 + §6 |
| 步骤 3 | 分类映射 → FGUI 标签（group/graph/image/text/btn/list） | §3 |
| 步骤 4 | 生成 package.xml + Main.xml + 子组件，按层级排列 | §5 |
| 步骤 5 | 对照 [FGUI_XML_SPEC.md](./FGUI_XML_SPEC.md) + [FGUI_PROJECT_SPEC.md](./FGUI_PROJECT_SPEC.md) 自检 | — |
| 步骤 6 | 输出文件清单 + 设计决策 | — |

---

## 8. 常见陷阱

| 陷阱 | 说明 |
|------|------|
| **margin 负值** | 蓝湖 SCSS 中的 `margin: 4px 48px 0 -65px` 需要正确处理负值累加 |
| **box-shadow 忽略** | FGUI 无 box-shadow，用 `<graph>` 模拟或忽略 |
| **两层文本重叠** | SCSS 中用负 margin 让两个 `<text>` 重叠（不同字体同位置），FGUI 中合并为一个 `<text>` |
| **border 独立节点** | SCSS 的 `border` 无法直接附加到其他元素，需独立一个 `<graph>` 节点 |
| **容器与背景分离** | `<view>` 有背景图 + 子元素时，先画 `<image>`（背景），子元素用 `<group>` 包裹 |

---

## 附录 A：SCSS 属性 → FGUI 速查

| SCSS 属性 | 提取模式 | FGUI 映射 |
|-----------|---------|----------|
| `width: (\d+)px` | 数值 | `size="w,"` 或 `size="w,h"` |
| `height: (\d+)px` | 数值 | `size=",h"` 或 `size="w,h"` |
| `margin: (\d+)px (\d+)px (\d+)px (\d+)px` | top right bottom left | x += left, y += top |
| `margin-left: (\d+)px` | 数值 | x += 数值 |
| `margin-top: (\d+)px` | 数值 | y += 数值 |
| `position: absolute` | 标志 | 以下 left/top 代替 margin |
| `left: (\d+)px` | 数值 | x = 父x + left |
| `top: (\d+)px` | 数值 | y = 父y + top |
| `color: rgba\((\d+),(\d+),(\d+),([\d.]+)\)` | R,G,B,A | `color="#RRGGBB"` (+ `alpha="A"`) |
| `background-color: rgba\((\d+),(\d+),(\d+),([\d.]+)\)` | R,G,B,A | `<graph fillColor="#RRGGBB" alpha="A"/>` |
| `background: url\((https://[^)]+)\)` | URL | 下载图片 → `<image src="[IMG_ID]"/>` |
| `font-size: (\d+)px` | 数值 | `fontSize="数值"` |
| `font-family: (.+)_Bold` | 字体名 | `bold="true"` + `font="ui://..."` |
| `border: (\d+)px solid rgba\((.+)\)` | 线宽,R,G,B,A | `<graph lineSize="w" lineColor="#RRGGBB"/>` |
| `border-radius: (\d+)px` | 数值 | `<graph corner="r,r,r,r"/>` |
| `box-shadow: (\d+)px (\d+)px` | x,y | 独立 `<graph>` 偏移节点 |
| `text-shadow: (\d+)px (\d+)px (\d+)px rgba\((.+)\)` | ox,oy,blur,R,G,B,A | `shadowOffset="ox,oy"` `shadowColor="#RRGGBB"` |
| `-webkit-text-stroke: (\d+)px rgba\((.+)\)` | 线宽,R,G,B,A | `strokeSize="w"` `strokeColor="#RRGGBB"` |
