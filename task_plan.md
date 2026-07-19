# Survivors-like 基础修复计划

目标：统一像素资源、方向动画、目标锁定与真实 Area2D 命中；不新增复杂玩法。

- [completed] 阶段 1：审计资源排列、透明度、帧基准和现有运行错误（不改代码）
- [completed] 阶段 2：整理玩家和史莱姆到统一 4 方向 idle/walk 资源
- [completed] 阶段 3：加入玩家状态机并验证移动、朝向和攻击动画
- [completed] 阶段 4：整理所有敌人、Hurtbox、TargetPoint 与碰撞层
- [completed] 阶段 5：重写目标锁定、Muzzle 发射和玩家子弹命中
- [completed] 阶段 6：接入蝙蝠、孢子、甲虫和 Boss
- [completed] 阶段 7：运行 180 秒战斗、精英、Boss、升级和重开验证

## 验收规则

- 每阶段仅在运行验证无解析或运行错误后进入下一阶段。
- 每阶段记录修改文件、手动测试步骤和剩余问题。

## 投射物视觉命中对齐回归

- [completed] 阶段 1：检查 TargetPoint、Sprite 与 Hurtbox 的相对位置
- [completed] 阶段 2：对齐五类敌人的 Hurtbox，并运行命中与战斗回归

## 边缘显示、敌方投射物与宝箱拾取回归

- [completed] 阶段 1：检查精灵原点、地图边界、投射物掩码和宝箱触发路径
- [completed] 阶段 2：修复并运行解析、宝箱与战斗回归

## 战斗回归：移动攻击与高速投射物

- [completed] 阶段 1：检查 Player、Weapon、Projectile、Hurtbox 与碰撞层
- [completed] 阶段 2：解除攻击动作对移动物理的阻塞
- [completed] 阶段 3：改为连续射线检测 EnemyHurtbox
- [completed] 阶段 4：运行 180 秒战斗、升级与重开回归

## 拾取、宝箱与实体碰撞回归

- [completed] 阶段 1：检查投射物、地图拾取物、ChestPanel 与实体碰撞层
- [completed] 阶段 2：修复子弹 EnemyBody/Hurtbox 接收者解析
- [completed] 阶段 3：实现地图宝箱拾取并复用稀有升级面板
- [completed] 阶段 4：替换统一道具资源、验证 60 秒战斗回归
