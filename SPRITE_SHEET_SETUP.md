# SpriteSheet 导入指南

## 需要的文件

你需要将以下两张图片保存到 `art/` 目录下：

### 1. `player_warrior.png` — 战士 SpriteSheet
- 来自你提供的**第一张图片**（黑发红披风持剑战士）
- 布局：7行 × 4列 = 28帧
- 每帧大小：约 16×16 像素（取决于图片总尺寸）
- 保存路径：`art/player_warrior.png`

### 2. `player_mage.png` — 法师 SpriteSheet（皮肤）
- 来自你提供的**第二张图片**（金发蓝袍法杖女法师）
- 布局：4行 × 4列 = 16帧
- 每帧大小：约 16×16 像素（取决于图片总尺寸）
- 保存路径：`art/player_mage.png`

## Godot 导入设置

保存文件后，在 Godot 编辑器中：

1. 打开 `art/` 文件夹
2. 选中 `player_warrior.png` 和 `player_mage.png`
3. 在右侧 **Import** 面板中设置：
   - **Filter**: `Nearest`（保持像素边缘清晰）
   - **Compress**: `Lossless`
   - **Mipmap**: 关闭

## 敌人 SpriteSheet

敌人 SpriteSheet 已由 `enemy_art_generator.py` 自动生成：
- `art/slime.png` — 史莱姆（4×4 = 16帧）
- `art/bat.png` — 蝙蝠（4×4 = 16帧）
- `art/spore.png` — 孢子（1×4 = 4帧）
- `art/beetle.png` — 甲虫（4×4 = 16帧）
- `art/boss.png` — Boss（4×4 = 16帧，48×48帧）

如需重新生成，运行：
```bash
python3 enemy_art_generator.py
```

## 工作流程

1. 将两张玩家 SpriteSheet 保存到 `art/` 目录
2. 在 Godot 中设置 Nearest 过滤
3. 运行游戏 → 主菜单选择战士/法师 → 开始游戏
4. 敌人动画会自动播放
