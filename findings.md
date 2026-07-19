# Findings

## 阶段 1：资源审计

- `art/player_mage.png` 与 `art/player_warrior.png` 均为 1536×1024、全不透明灰底；帧不从画布左上角规则开始，不能等分后直接作为运行时 spritesheet。
- 运行时玩家资源是 `art/processed/player_mage_sheet.png`（4×4）与 `player_warrior_sheet.png`（5×5），尺寸均为 1254×1254；网格存在 313.5px / 250.8px 的非整数帧宽。
- 运行时玩家帧脚底位置波动：法师 136..314px、战士 203..251px；横向中心也有明显偏差，当前资源会导致移动抖动/跳动。
- 当前敌人均为透明资源，但仅有 4×2 网格；史莱姆、孢子、甲虫的帧脚底偏差分别为 26px、22px、3px，不能保证稳定的角色基准线。
- Boss 192×192 帧相对普通敌人 128×128 帧不统一；玩家运行时帧远大于两者，现有缩放是补偿而不是统一规格。
- 原始玩家素材中混有多方向、动作和水印；方向排列与四方向 idle/walk 规格并不一致。

## 阶段 2：规范化资源

- 新建 `art/processed/player_mage_4dir.png`：192×192 RGBA，4×4，单帧 48×48；行顺序为 down、left、right、up，脚底固定在 y=44。
- 新建 `art/processed/slime_4dir.png`：192×192 RGBA，4×4，单帧 48×48；四行复用弹跳帧，脚底固定在 y=44。
- 当前阶段只生成规范化资源，尚未替换场景节点或旧动画脚本；攻击帧将在阶段 3 的状态机中独立接入。

## 阶段 3：玩家状态与方向动画

- `AnimatedSprite2D` 动态加载规范化资源；法师与战士均按 down、left、right、up 创建 idle、walk、attack 动画。
- 玩家状态优先级为 DEAD、HURT、ATTACK、MOVE、IDLE；攻击与受击时冻结移动，攻击结束后再回到移动或待机，避免动画相互覆盖。
- `Muzzle` 已作为玩家直接子节点加入；当前仅完成位置基准，实际从该节点发射将在阶段 5 接入。
- 阶段运行通过。手动验证：在主菜单选择法师或战士，进入游戏后分别进行四方向移动与自动攻击，观察停下后保持最后朝向且攻击不被行走动画打断。
- 剩余问题：锁定目标、真实碰撞和伤害仍使用旧链路，尚未验证。

## 阶段 4：敌人统一资源与目标点

- 新建 `bat_4dir.png`、`spore_4dir.png`、`beetle_4dir.png`、`boss_4dir.png`，均为 192×192 RGBA、4×4、48×48 固定帧；普通敌人脚底基准为 y=44，Boss 以两倍显示维持同一逻辑规格。
- 五类敌人均改用 `AnimatedSprite2D`，由 `EnemyBase` 生成 down、left、right、up 的 idle/walk 动画；每个敌人增加 `TargetPoint`，保留既有 Hurtbox 分组。
- 运行初次发现动态动画生成中条件数组与 `Array[int]` 不兼容，已改为直接按帧数循环；复测无项目解析、动画或运行时错误。
- 阶段运行通过。手动验证：在游戏中等待或主动接近各敌人，确认移动时贴图不跳动、敌人中央落点稳定；Boss 与普通敌人均有可用 `TargetPoint`。
- 剩余问题：碰撞层仍沿用旧配置，子弹仍未按 Hurtbox 与 TargetPoint 的统一接口工作，留待阶段 5。

## 阶段 5：锁定目标、Muzzle 与真实命中

- 新增 `TargetScanner`：只在当前目标失效或离开攻击范围时重新选择敌人，避免每帧切换目标。
- 玩家开始攻击时保存 `current_attack_target`；攻击动画第 3 帧发射，发射时读取该目标的 `TargetPoint.global_position`，目标已失效则跳过本次攻击。
- 子弹从 `Player/Muzzle.global_position` 生成，保存 `owner_node`、归一化后的方向、速度、伤害和生命周期；默认命中一次，现有穿透升级仍可增加命中次数。
- 玩家子弹层为 4、掩码为敌方层 3；敌方 Hurtbox 为敌方层 3、掩码为玩家子弹层 4。玩家 Hurtbox 调整为玩家层 2、掩码为敌方子弹层 5；敌人本体调整为敌方层 3。
- 命中只通过 `Area2D.area_entered` 识别 `enemy_hurtbox`，再调用 `Enemy.receive_damage(amount, source)`；伤害数字与闪白由统一受伤接口触发。
- `debug_combat` 默认关闭，开启 Player 的该属性后显示朝向、Muzzle、锁定连线、玩家/敌人碰撞近似范围、TargetPoint、动画状态和子弹方向线。
- 阶段运行通过。手动验证：启用 Player 的 `debug_combat`，进入游戏后绕着两个敌人移动，确认锁定线不因距离微小变化跳转；观察子弹从黄色 Muzzle 点朝紫色 TargetPoint 飞行，命中后敌人闪白并出现伤害数字。
- 剩余问题：Boss 和远程敌人的攻击帧仍是旧行为，需要在阶段 6 按新的 Player Hurtbox 层与 TargetPoint 再次检查。

## 阶段 6：敌人接入

- SpawnDirector 已按 30 秒、60 秒、100 秒依次加入蝙蝠、孢子、铁甲虫，并在 170 秒生成 Molten Guardian Boss；60 秒和 120 秒精英波保留。
- 孢子与 Boss 的敌方子弹保存发射者、归一化方向，并使用敌方子弹层 5、掩码 World+Player；玩家子弹同步使用 World+Enemy。
- 蝙蝠与甲虫使用 EnemyBase 的统一四方向移动动画；孢子使用待机动画射击；Boss 使用统一目标点和 Hurtbox，保留原有冲锋/环射行为。
- 阶段运行通过。手动验证：等待至 30/60/100 秒观察新敌人进入；60 秒后站在孢子射程内，确认其子弹只在玩家 Hurtbox 命中时造成伤害；170 秒确认 Boss 出现并有生命条。
- 剩余问题：尚未完成完整 180 秒实战模拟与界面交互式升级/重开回归，留待阶段 7。

## 阶段 7：完整回归

- 首次 180 秒模拟发现两项实际问题：死亡掉落在物理查询回调中同步生成节点、已释放目标传给强类型扫描函数。两者已分别改为延迟死亡清理和先做实例有效性检查。
- 新增仅在命令行传入 `--combat-soak` 时启用的测试辅助：自动选择首个升级、忽略玩家伤害、180 秒后调用与结果界面一致的重开路径；正常启动不受影响。
- 以 Godot 4.7 无头、固定 60 FPS 运行 10,900 帧。最终日志记录 `COMBAT_SOAK: 180 seconds reached; restart path invoked`，未出现项目解析、脚本或运行时错误。
- 手动验证：正常启动（不传测试参数）后，在 Player Inspector 将 `debug_combat` 打开；四方向移动并观察朝向、Muzzle 和锁定线；等到 30/60/100/170 秒确认敌人/Boss；升级时点击任意卡片，再在结果界面点击 Restart。
- 剩余问题：未进行 GUI 截图级的人工视觉验收；`debug_combat` 的碰撞显示是轻量近似框，实际命中仍以 CollisionShape2D 为准。

## 战斗回归：移动攻击与高速投射物

- 根因一：`AnimatedPlayer._physics_process()` 在 `ATTACK` 时清空速度并提前返回，导致攻击动画阻断 `move_and_slide()`。
- 修复一：将 `state` 限定为 IDLE/MOVE，新增独立的 `action_state`（NONE/ATTACK/HURT/DEAD）。攻击只播放视觉动画和在指定帧发射，移动循环继续执行；受击和死亡仍会中断移动。
- 根因二：`Bullet._physics_process()` 仅以离散位置移动并依赖 `area_entered`，高速投射物可能在两帧之间越过 Hurtbox。
- 修复二：玩家子弹每个物理帧用 `PhysicsRayQueryParameters2D` 检查当前位置到下一位置的完整线段；命中 EnemyHurtbox 后通过其 `damage_receiver` 元数据调用 `receive_damage()`，并用 `has_hit` 保证默认只伤害一次。
- 碰撞层统一：World=1、Player=2、Enemy=3、PlayerProjectile=4、EnemyProjectile=5、Pickup=6、PlayerHurtbox=7、EnemyHurtbox=8；玩家子弹 mask=World+EnemyHurtbox，敌方子弹 mask=World+PlayerHurtbox。
- 修改文件：`scripts/player/animated_player.gd`、`scripts/bullet/bullet.gd`、`scripts/enemy/enemy_base.gd`、`scenes/player.tscn`、`scenes/bullet.tscn`、`scenes/enemy/enemy_bullet.tscn` 与五个敌人场景。
- 验证：Godot 4.7 解析扫描、主场景启动和固定 60 FPS 的 10,900 帧战斗回归均通过；最终日志确认到达 180 秒并执行重开，未出现项目错误。
- 手动验证：正常启动后按住 WASD/方向键靠近敌人，确认攻击时角色持续移动；在 Player Inspector 开启 `debug_combat`，观察绿色射线路径穿过高速子弹的完整移动距离，确认命中怪物立即闪白/扣血。
- 剩余问题：没有添加新的穿透实现；当前基础子弹按要求只命中一次后销毁，现有穿透数值不参与连续射线的多目标穿透。

## 拾取、宝箱与实体碰撞回归

- 子弹漏判根因：射线掩码只包含 World + EnemyHurtbox；射线先打到 EnemyBody 时只销毁子弹，未解析并调用敌人的 `receive_damage()`。现已同时检测 EnemyBody，并从 EnemyBody 或 Hurtbox 元数据解析伤害接收者。
- 宝箱根因：项目中没有地图 Chest 节点，精英击杀信号直接打开 UI。现新增 `ChestPickup` Area2D，精英死亡后掉落该对象；玩家进入拾取范围才调用现有 `ChestPanel.open_chest()`，并以 opened 标记确保只触发一次。
- 事件道具根因：Area2D 位于 layer 0 且只监听 World，无法可靠检测 Player Body。事件道具、XP orb、Chest 统一为 Pickup layer=32、mask=Player layer=2。
- 普通敌人现在有 Player+Enemy 碰撞掩码，并在 18px 距离内停止继续推进，避免与玩家长期重合；玩家武器不参与该逻辑。
- 新资源：`art/processed/pickup_xp_gem.png`、`pickup_heal_fruit.png`、`pickup_chest.png`、`pickup_rune.png`、`pickup_bomb.png`。均为透明 32×32 PNG，并在场景节点强制使用 Nearest 过滤。
- 验证：宝箱测试日志依次输出 ready、player entered、pickup triggered、reward granted、removed；子弹调试日志显示 ray hit Hurtbox 后 damage applied；60 秒固定步长战斗回归无项目错误。
- 修改文件：`scripts/bullet/bullet.gd`、`scripts/enemy/enemy_base.gd`、`scripts/components/chest_pickup.gd`、`scripts/ui/chest_panel.gd`、`scenes/items/chest_pickup.tscn`、`scenes/main.gd`、所有 event item/XP orb/敌人场景，以及五张 processed pickup PNG。
- 手动验证：正常启动后，击败精英并走近掉落宝箱；确认 UI 仅出现一次。按 F3 后按 F4 生成道具并走近，确认直接生效且不阻挡移动。将 Player 的 `debug_combat` 打开后，观察贴脸敌人无法重合且子弹命中输出射线日志。

## 投射物视觉命中对齐回归

- 根因：普通敌人的 `TargetPoint` 位于身体中心上方（y=-18），Boss 位于 y=-36；但 Hurtbox 均仍在根节点/脚底附近。子弹正确瞄向 TargetPoint 后会穿过可见身体，却错过脚底 Hurtbox。
- 修复：史莱姆、蝙蝠、孢子和铁甲虫的 Hurtbox 移至 `(0, -18)` 并扩展至 `20×28`；Molten Guardian Boss 移至 `(0, -36)` 并扩展至 `30×38`（随 Boss 根节点缩放）。这使碰撞区域与显示身体及 TargetPoint 保持一致。
- 修改文件：`scenes/enemy/slime.tscn`、`bat.tscn`、`spore.tscn`、`beetle.tscn`、`boss_molten_guardian.tscn`。
- 验证：Godot 4.7 解析扫描通过；`--debug-combat` 日志反复记录 `ray hit Hurtbox` 后紧接 `damage applied`；固定 60 FPS、4,000 帧战斗回归无项目解析、脚本或运行错误。
- 手动验证：正常启动并开启 `debug_combat`，从不同角度射击每种敌人的身体中心；子弹应在身体区域立即销毁并扣血，不再需要打到脚下。

## 边缘显示、敌方投射物与宝箱拾取回归

- 边缘显示根因：玩家和普通敌人的 48px 精灵以脚底为原点、向上延伸 44px，但地图坐标可被夹至 y=0，导致顶部显示被裁切。玩家移动边界及普通敌人随机生成边界均改为保留完整精灵画布。
- 敌方投射物：`EnemyBullet` 的 body 回调现在只响应世界 `StaticBody2D`；玩家伤害仍只在 `player_hurtbox` Area2D 中触发，敌人实体不会成为敌方投射物命中对象。
- 宝箱：保留 Area2D 进入回调，并增加 24px 半径的物理帧距离检测；角色从任意方向进入范围都会复用同一个一次性领取流程。
- 修改文件：`scripts/player/animated_player.gd`、`scripts/enemy/spawn_director.gd`、`scripts/enemy/enemy_bullet.gd`、`scripts/components/chest_pickup.gd`。
- 验证：Godot 4.7 解析通过；`--chest-test --debug-combat` 依次输出 ready、pickup triggered、reward granted、removed；固定 60 FPS、4,000 帧战斗回归无项目错误。
