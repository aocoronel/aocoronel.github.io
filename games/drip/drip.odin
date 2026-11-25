package drip

import "core:math"
import ray "vendor:raylib"

MAX_CIRCLES :: 15

Particle :: struct {
	position: ray.Vector2,
	velocity: ray.Vector2,
	life:     f32,
	color:    ray.Color,
}

Circle :: struct {
	position:     ray.Vector2,
	velocity:     ray.Vector2,
	radius:       f32,
	active:       bool,
	respawnTimer: f32,
}

Boss :: struct {
	position:      ray.Vector2,
	velocity:      ray.Vector2,
	radius:        f32,
	rotation:      f32,
	active:        bool,
	laserActive:   bool,
	laserTimer:    f32,
	laserDuration: f32,
	laserCharging: bool,
	laserAngle:    f32,
}

SCISSOR_TRAIL_LENGTH :: 75

scissor_size: i32 = 25
scissor_reset_timer: f32 = 0

Scissor :: struct {
	position:   ray.Vector2,
	velocity:   ray.Vector2,
	timer:      f32,
	dashTime:   f32,
	dashing:    bool,
	active:     bool,
	trail:      [SCISSOR_TRAIL_LENGTH]ray.Vector2,
	trailIndex: i32,
}


MAX_BOSS_BLADES :: 20

BossBlade :: struct {
	position:   ray.Vector2,
	velocity:   ray.Vector2,
	lifetime:   f32,
	active:     bool,
	orbitAngle: f32,
	orbitTimer: f32,
}

bossBlades: [MAX_BOSS_BLADES]BossBlade
bossBladeTimer: f32 = 0

// Bullet hell
circle_evil: bool = false

max_player_health: f32 = 200.0
player_health: f32 = max_player_health

is_game_over: bool = false

enemyPos: ray.Vector2 = {100, 100}
enemyVel: ray.Vector2 = {3.0, 2.5}
enemyRotation: f32 = 0.0
enemy_active: bool = false
enemyRadius: f32 = 70.0
enemyGrowTimer: f32 = 0.0

score: i32 = 0

timer: f32 = 0
max_time: f32 = 180.0

win: bool = false

main :: proc() {
	screenWidth: i32 : 1800
	screenHeight: i32 : 1000

	ray.InitWindow(screenWidth, screenHeight, "Drip")
	ray.InitAudioDevice()

	slice: ray.Sound = ray.LoadSound("./assets/slice.ogg")
	music: ray.Sound = ray.LoadSound("./assets/music.ogg")

	musicStarted: bool = false

	ray.SetTargetFPS(60)

	position: ray.Vector2 = {400, 225}
	rotation: f32 = 0.0
	radius: f32 = 40.0

	teeth: i32 = 12

	shake: f32 = 0.0

	circles: [MAX_CIRCLES]Circle

	for i: i32 = 0; i < MAX_CIRCLES; i += 1 {
		circles[i].position = {
			cast(f32)ray.GetRandomValue(50, screenWidth - 50),
			cast(f32)ray.GetRandomValue(50, screenHeight - 50),
		}
		circles[i].velocity = {
			cast(f32)ray.GetRandomValue(-3, 3),
			cast(f32)ray.GetRandomValue(-3, 3),
		}
		circles[i].radius = cast(f32)ray.GetRandomValue(10, 20)
		circles[i].active = true
		circles[i].respawnTimer = 0.0
	}

	flash: f32 = 0.0

	scissor: Scissor
	{
		scissor.position = {cast(f32)screenWidth - 100, cast(f32)screenHeight - 100}
		scissor.timer = 0
		scissor.dashing = false
		scissor.trailIndex = 0
	}

	for i: i32 = 0; i < SCISSOR_TRAIL_LENGTH; i += 1 {
		scissor.trail[i] = scissor.position
	}

	finalBoss: Boss
	finalBoss.active = false
	{
		finalBoss.position = {cast(f32)screenWidth + 200, cast(f32)screenHeight / 2.0}
		finalBoss.radius = 100.0
		finalBoss.rotation = 0.0
		finalBoss.velocity = {0, 0}
		finalBoss.laserActive = false
		finalBoss.laserTimer = 0.0
		finalBoss.laserDuration = 2.0
	}

	play: bool = false

	for !ray.WindowShouldClose() {
		if !play {
			ray.DrawRectangle(0, 0, screenWidth, screenHeight, ray.Fade(ray.BLACK, 0.7))
			ray.DrawText(
				"Press [Enter] to start",
				screenWidth / 2 - 250,
				screenHeight / 2 - 40,
				50,
				ray.GREEN,
			)

			if ray.IsKeyPressed(.ENTER) {
				play = true
			}
		}
		if play && !is_game_over && !win {
			dt: f32 = ray.GetFrameTime()
			timer += dt
			flash -= ray.GetFrameTime() * 3.0

			enemyGrowTimer += dt
			if enemyGrowTimer >= 10.0 {
				enemyRadius += 5.0
				enemyGrowTimer = 0.0
				scissor_reset_timer += 0.25
			}

			if !finalBoss.active && timer >= 80.0 {
				finalBoss.active = true
				finalBoss.position = {cast(f32)screenWidth - 100, cast(f32)screenHeight / 2.0}
				finalBoss.velocity = {0, 0}
				bossBladeTimer = 0.0
			}

			if !enemy_active && timer >= 10.0 {
				enemy_active = true
			}

			if !scissor.active && timer >= 30.0 {
				scissor.active = true
			}

			if !circle_evil && timer >= 100.0 {
				circle_evil = true
			}

			if circle_evil {
				score += 1
			}

			if flash < 0 {
				flash = 0
			}

			if !musicStarted {
				ray.PlaySound(music)
				musicStarted = true
			}

			position = ray.GetMousePosition()
			rotation += 8.0

			enemyRotation += 6.0

			for i: i32 = 0; i < MAX_CIRCLES; i += 1 {

				if !circles[i].active {
					circles[i].respawnTimer -= ray.GetFrameTime()

					if circles[i].respawnTimer <= 0 {
						circles[i].position = {
							cast(f32)ray.GetRandomValue(50, screenWidth - 50),
							cast(f32)ray.GetRandomValue(50, screenHeight - 50),
						}
						circles[i].active = true
					}
					continue
				}

				circles[i].position.x += circles[i].velocity.x
				circles[i].position.y += circles[i].velocity.y

				if circles[i].position.x <= 0 || circles[i].position.x >= cast(f32)screenWidth {
					circles[i].velocity.x *= -1
				}

				if circles[i].position.y <= 0 || circles[i].position.y >= cast(f32)screenHeight {
					circles[i].velocity.y *= -1
				}

				dx: f32 = circles[i].position.x - position.x
				dy: f32 = circles[i].position.y - position.y
				dist: f32 = math.sqrt(dx * dx + dy * dy)

				if !circle_evil {
					if dist < radius * 0.75 {
						circles[i].active = false
						circles[i].respawnTimer = 1.5
						ray.PlaySound(slice)
						score += 10
						flash = 1.0
						shake = 1.0
					}
				} else {
					if dist < radius * 0.75 {
						circles[i].active = false
						circles[i].respawnTimer = 1.5

						player_health -= 5
						shake = 0.5
					}
				}
			}

			if finalBoss.active {
				bossBladeTimer += ray.GetFrameTime()

				finalBoss.rotation += 3.0

				dir: ray.Vector2 = {
					position.x - finalBoss.position.x,
					position.y - finalBoss.position.y,
				}
				len: f32 = math.sqrt(dir.x * dir.x + dir.y * dir.y)
				if len > 0 {
					dir.x /= len
					dir.y /= len
				}
				bossSpeed: f32 = 2.5
				finalBoss.velocity.x = dir.x * bossSpeed
				finalBoss.velocity.y = dir.y * bossSpeed

				finalBoss.position.x += finalBoss.velocity.x
				finalBoss.position.y += finalBoss.velocity.y

				bossTeeth: i32 = 24
				angleStep: f32 = 360.0 / cast(f32)bossTeeth

				for i: i32 = 0; i < bossTeeth; i += 1 {
					angle1: f32 =
						(finalBoss.rotation + cast(f32)i * cast(f32)angleStep) * ray.DEG2RAD
					angle2: f32 =
						(finalBoss.rotation + cast(f32)(i + 1) * cast(f32)angleStep) * ray.DEG2RAD

					r1: f32 = (i % 2 == 0) ? finalBoss.radius : finalBoss.radius * 0.7
					r2: f32 = ((i + 1) % 2 == 0) ? finalBoss.radius : finalBoss.radius * 0.7

					p1: ray.Vector2 = {
						finalBoss.position.x + math.cos(angle1) * r1,
						finalBoss.position.y + math.sin(angle1) * r1,
					}
					p2: ray.Vector2 = {
						finalBoss.position.x + math.cos(angle2) * r2,
						finalBoss.position.y + math.sin(angle2) * r2,
					}

					ray.DrawTriangle(finalBoss.position, p1, p2, ray.RED)
					ray.DrawLineV(p1, p2, ray.RED)
					ray.DrawCircleV(finalBoss.position, 15, ray.YELLOW)
					ray.DrawCircleV(finalBoss.position, 7, ray.BLACK)
				}

				dx: f32 = finalBoss.position.x - position.x
				dy: f32 = finalBoss.position.y - position.y
				dist: f32 = math.sqrt(dx * dx + dy * dy)
				if dist < finalBoss.radius * 0.8 + radius * 0.8 {
					player_health -= 25.0 * ray.GetFrameTime()
					shake = 30.0
					ray.PlaySound(slice)
					flash = 1.0
					if (player_health <= 0) {
						player_health = 0
						is_game_over = true
					}
				}

				finalBoss.laserTimer += ray.GetFrameTime()

				if finalBoss.laserTimer >= 8.0 && !finalBoss.laserActive {
					finalBoss.laserActive = true
					finalBoss.laserTimer = 0.0
				}

				finalBoss.laserTimer += ray.GetFrameTime()

				if finalBoss.laserTimer >= 8.0 &&
				   !finalBoss.laserCharging &&
				   !finalBoss.laserActive {
					finalBoss.laserCharging = true
					finalBoss.laserTimer = 0.0

					dir: ray.Vector2 = {
						position.x - finalBoss.position.x,
						position.y - finalBoss.position.y,
					}
					len: f32 = math.sqrt(dir.x * dir.x + dir.y * dir.y)
					if len > 0 {
						dir.x /= len
						dir.y /= len
					}
					finalBoss.laserAngle = math.atan2(dir.y, dir.x)
				}

				if finalBoss.laserCharging {
					dir: ray.Vector2 = {
						position.x - finalBoss.position.x,
						position.y - finalBoss.position.y,
					}
					len: f32 = math.sqrt(dir.x * dir.x + dir.y * dir.y)
					if (len > 0) {
						dir.x /= len
						dir.y /= len
					}
					targetAngle: f32 = math.atan2(dir.y, dir.x)

					turnSpeed: f32 = 6.0
					diff: f32 = targetAngle - finalBoss.laserAngle

					for diff > math.PI {
						diff -= 2 * math.PI
					}
					for diff < -math.PI {
						diff += 2 * math.PI
					}

					finalBoss.laserAngle += diff * ray.GetFrameTime() * turnSpeed

					warningLength: f32 = 600.0
					laserEnd: ray.Vector2 = {
						finalBoss.position.x + math.cos(finalBoss.laserAngle) * warningLength,
						finalBoss.position.y + math.sin(finalBoss.laserAngle) * warningLength,
					}
					ray.DrawLineEx(finalBoss.position, laserEnd, 6, ray.Fade(ray.YELLOW, 0.5))

					if finalBoss.laserTimer >= 1.5 {
						finalBoss.laserCharging = false
						finalBoss.laserActive = true
						finalBoss.laserTimer = 0.0
						finalBoss.laserDuration = 2.0
					}
				}

				if finalBoss.laserActive {
					laserLength: f32 = 2000.0
					laserEnd: ray.Vector2 = {
						finalBoss.position.x + math.cos(finalBoss.laserAngle) * laserLength,
						finalBoss.position.y + math.sin(finalBoss.laserAngle) * laserLength,
					}

					ray.DrawLineEx(finalBoss.position, laserEnd, 24, ray.RED)
					ray.DrawLineEx(finalBoss.position, laserEnd, 6, ray.YELLOW)

					p: ray.Vector2 = position
					a: ray.Vector2 = finalBoss.position
					b: ray.Vector2 = laserEnd
					ab: ray.Vector2 = {b.x - a.x, b.y - a.y}
					ap: ray.Vector2 = {p.x - a.x, p.y - a.y}
					t: f32 = (ap.x * ab.x + ap.y * ab.y) / (ab.x * ab.x + ab.y * ab.y)
					t = math.max(0.0, math.min(1.0, t))
					closest: ray.Vector2 = {a.x + ab.x * t, a.y + ab.y * t}
					dx: f32 = p.x - closest.x
					dy: f32 = p.y - closest.y
					distToLaser: f32 = math.sqrt(dx * dx + dy * dy)

					if distToLaser < radius {
						player_health -= 50.0 * ray.GetFrameTime()
						shake = 50.0
						flash = 1.0
						if (player_health <= 0) {
							player_health = 0
							is_game_over = true
						}
					}

					finalBoss.laserDuration -= ray.GetFrameTime()
					if finalBoss.laserDuration <= 0 {
						finalBoss.laserActive = false
						finalBoss.laserTimer = 0.0
					}
				}

				if bossBladeTimer >= 2.0 {
					bladesToSpawn: i32 = MAX_BOSS_BLADES
					spread: f32 = ray.PI / 2

					for i: i32 = 0; i < MAX_BOSS_BLADES && bladesToSpawn > 0; i += 1 {
						if !bossBlades[i].active {
							t: f32 =
								cast(f32)(MAX_BOSS_BLADES - bladesToSpawn) /
								cast(f32)(bladesToSpawn - 1)
							angle: f32 = -spread / 2 + t * spread

							bossBlades[i].active = true
							bossBlades[i].position = finalBoss.position
							bossBlades[i].orbitAngle = angle
							bossBlades[i].orbitTimer = 0.5
							bossBlades[i].lifetime = 1.0 + 0.5

							bladesToSpawn -= 1
						}
					}
				}

				for i: i32 = 0; i < MAX_BOSS_BLADES; i += 1 {
					if bossBlades[i].active {
						if bossBlades[i].orbitTimer > 0 {

							bossBlades[i].orbitTimer -= ray.GetFrameTime()
							radius: f32 = 50.0
							bossBlades[i].orbitAngle += 5.0 * ray.GetFrameTime()
							bossBlades[i].position.x =
								finalBoss.position.x + math.cos(bossBlades[i].orbitAngle) * radius
							bossBlades[i].position.y =
								finalBoss.position.y + math.sin(bossBlades[i].orbitAngle) * radius
						} else {
							if bossBlades[i].lifetime > 0.5 {
								dir: ray.Vector2 = {
									position.x - bossBlades[i].position.x,
									position.y - bossBlades[i].position.y,
								}
								len: f32 = math.sqrt(dir.x * dir.x + dir.y * dir.y)
								if len > 0 {
									dir.x /= len
									dir.y /= len
								}
								bladeSpeed: f32 = 10.0
								bossBlades[i].velocity.x = dir.x * bladeSpeed
								bossBlades[i].velocity.y = dir.y * bladeSpeed
							}

							bossBlades[i].position.x += bossBlades[i].velocity.x
							bossBlades[i].position.y += bossBlades[i].velocity.y
						}

						dx: f32 = bossBlades[i].position.x - position.x
						dy: f32 = bossBlades[i].position.y - position.y
						dist: f32 = math.sqrt(dx * dx + dy * dy)
						if dist < 15.0 {
							player_health -= 25.0 * ray.GetFrameTime()
							shake = 25.0
							flash = 1.0
							if (player_health <= 0) {
								player_health = 0
								is_game_over = true
							}
						}

						bossBlades[i].lifetime -= ray.GetFrameTime()
						if bossBlades[i].lifetime <= 0 {
							bossBlades[i].active = false
						}

						ray.DrawCircleV(bossBlades[i].position, 8, ray.ORANGE)
					}
				}
			}

			if (scissor.active) {
				scissor.timer += ray.GetFrameTime()

				if !scissor.dashing && scissor.timer > 3.0 {

					dir: ray.Vector2 = {
						position.x - scissor.position.x,
						position.y - scissor.position.y,
					}

					len: f32 = math.sqrt(dir.x * dir.x + dir.y * dir.y)
					if len > 0 {
						dir.x /= len
						dir.y /= len
					}

					scissor.velocity.x = dir.x * 12.0
					scissor.velocity.y = dir.y * 12.0

					scissor.dashing = true
					scissor.dashTime = 0.3
				}

				if scissor.dashing {
					scissor.position.x += scissor.velocity.x
					scissor.position.y += scissor.velocity.y

					scissor.dashTime -= ray.GetFrameTime()

					if scissor.dashTime <= 0 {
						scissor.dashing = false
						scissor.timer = scissor_reset_timer
					}
				} else {
					followSpeed: f32 = 3.0
					dir: ray.Vector2 = {
						position.x - scissor.position.x,
						position.y - scissor.position.y,
					}
					len: f32 = math.sqrt(dir.x * dir.x + dir.y * dir.y)
					if (len > 0) {
						dir.x /= len
						dir.y /= len
						scissor.position.x += dir.x * followSpeed
						scissor.position.y += dir.y * followSpeed
					}
				}

				scissor.trail[scissor.trailIndex] = scissor.position
				scissor.trailIndex = (scissor.trailIndex + 1) % SCISSOR_TRAIL_LENGTH
			}

			dx: f32 = enemyPos.x - position.x
			dy: f32 = enemyPos.y - position.y
			dist: f32 = math.sqrt(dx * dx + dy * dy)

			if dist < (radius * 0.7 + enemyRadius * 0.7) {
				damage: f32 = 30.0 * ray.GetFrameTime()

				player_health -= damage
				shake = 15.0
				flash = 1.0

				if player_health <= 0 {
					player_health = 0
					is_game_over = true
				}
			}

			shake *= 0.9

			shakeOffset: ray.Vector2 = {
				cast(f32)ray.GetRandomValue(cast(i32)-shake, cast(i32)shake),
				cast(f32)ray.GetRandomValue(cast(i32)-shake, cast(i32)shake),
			}

			ray.BeginDrawing()
			ray.ClearBackground(ray.BLACK)

			camera: ray.Camera2D
			camera.target = {0, 0}
			camera.offset = shakeOffset
			camera.rotation = 0
			camera.zoom = 1.0

			ray.BeginMode2D(camera)

			if !circle_evil {
				for i: i32 = 0; i < MAX_CIRCLES; i += 1 {
					if (circles[i].active) {
						ray.DrawCircleV(circles[i].position, circles[i].radius, ray.SKYBLUE)
					}
				}
			} else {
				for i: i32 = 0; i < MAX_CIRCLES; i += 1 {
					if (circles[i].active) {
						ray.DrawCircleV(circles[i].position, circles[i].radius, ray.RED)
					}
				}
			}

			angleStep: f32 = 360.0 / cast(f32)(teeth * 2)
			base: ray.Color = ray.WHITE

			enemyColor: ray.Color = ray.RED
			if enemy_active {
				for i: i32 = 0; i < teeth * 2; i += 1 {
					angle1: f32 = (enemyRotation + cast(f32)i * angleStep) * ray.DEG2RAD
					angle2: f32 = (enemyRotation + cast(f32)(i + 1) * angleStep) * ray.DEG2RAD

					r1: f32 = enemyRadius if (i % 2 == 0) else enemyRadius * 0.6
					r2: f32 = enemyRadius if ((i + 1) % 2 == 0) else enemyRadius * 0.6

					p1: ray.Vector2 = {
						enemyPos.x + math.cos(angle1) * r1,
						enemyPos.y + math.sin(angle1) * r1,
					}
					p2: ray.Vector2 = {
						enemyPos.x + math.cos(angle2) * r2,
						enemyPos.y + math.sin(angle2) * r2,
					}

					ray.DrawTriangle(enemyPos, p1, p2, enemyColor)
					ray.DrawLineV(p1, p2, ray.RED)
				}

				dir: ray.Vector2 = {position.x - enemyPos.x, position.y - enemyPos.y}
				len: f32 = math.sqrt(dir.x * dir.x + dir.y * dir.y)
				if len > 0 {
					dir.x /= len
					dir.y /= len
				}

				enemySpeed: f32 = 5.0

				enemyVel.x = dir.x * enemySpeed
				enemyVel.y = dir.y * enemySpeed

				enemyPos.x += enemyVel.x
				enemyPos.y += enemyVel.y

				ray.DrawCircleV(enemyPos, 10, ray.RED)
			}

			for i: i32 = 0; i < teeth * 2; i += 1 {
				angle1: f32 = (rotation + cast(f32)i * angleStep) * ray.DEG2RAD
				angle2: f32 = (rotation + cast(f32)(i + 1) * angleStep) * ray.DEG2RAD

				r1: f32 = radius if (i % 2 == 0) else radius * 0.6
				r2: f32 = radius if ((i + 1) % 2 == 0) else radius * 0.6

				p1: ray.Vector2 = {
					position.x + math.cos(angle1) * r1,
					position.y + math.sin(angle1) * r1,
				}
				p2: ray.Vector2 = {
					position.x + math.cos(angle2) * r2,
					position.y + math.sin(angle2) * r2,
				}

				ray.DrawTriangle(position, p1, p2, base)
				ray.DrawLineV(p1, p2, ray.WHITE)
			}

			ray.DrawCircleV(position, 10, ray.WHITE)

			if scissor.active {
				for i: i32 = 0; i < SCISSOR_TRAIL_LENGTH; i += 1 {
					idx: i32 = (scissor.trailIndex + i) % SCISSOR_TRAIL_LENGTH
					dx: f32 = scissor.trail[idx].x - position.x
					dy: f32 = scissor.trail[idx].y - position.y
					dist: f32 = math.sqrt(dx * dx + dy * dy)

					bodyRadius: f32 =
						cast(f32)scissor_size *
						((cast(f32)SCISSOR_TRAIL_LENGTH - cast(f32)i) /
								cast(f32)SCISSOR_TRAIL_LENGTH)
					if (dist < bodyRadius) {
						player_health -= 30.0 * ray.GetFrameTime()
						shake = 20.0
						flash = 1.0

						if (player_health <= 0) {
							player_health = 0
							is_game_over = true
						}
					}
				}

				wormRadius: f32 = 20.0
				segmentCount: i32 = SCISSOR_TRAIL_LENGTH

				for i: i32 = 0; i < segmentCount; i += 1 {
					idx: i32 = (scissor.trailIndex + i) % segmentCount
					alpha: f32 = cast(f32)(segmentCount - i) / cast(f32)segmentCount
					ray.DrawCircleV(
						scissor.trail[idx],
						wormRadius,
						ray.Fade(ray.WHITE, alpha * 0.8),
					)
				}

				ray.DrawCircleV(
					scissor.position,
					wormRadius,
					ray.RED if scissor.dashing else ray.WHITE,
				)

				angleToPlayer: f32 = math.atan2(
					position.y - scissor.position.y,
					position.x - scissor.position.x,
				)

				bladeCount: i32 = 5
				bladeLength: f32 = wormRadius * 1.5
				bladeSpread: f32 = ray.PI / 3

				for i: i32 = 0; i < bladeCount; i += 1 {
					t: f32 = cast(f32)i / cast(f32)(bladeCount - 1)
					angle: f32 = angleToPlayer - bladeSpread / 2 + t * bladeSpread
					bladeTip: ray.Vector2 = {
						scissor.position.x + math.cos(angle) * bladeLength,
						scissor.position.y + math.sin(angle) * bladeLength,
					}
					ray.DrawLineEx(scissor.position, bladeTip, 4, ray.WHITE)
				}
			}

			if flash > 0 {
				ray.DrawRectangle(0, 0, screenWidth, screenHeight, ray.Fade(ray.RED, flash * 0.1))
			}

			barWidth: i32 = 200
			barHeight: i32 = 20

			ray.DrawRectangle(20, 80, barWidth, barHeight, ray.DARKGRAY)
			ray.DrawRectangle(
				20,
				80,
				cast(i32)(cast(f32)barWidth * cast(f32)(player_health / max_player_health)),
				barHeight,
				ray.GREEN,
			)
			ray.DrawRectangleLines(20, 80, barWidth, barHeight, ray.WHITE)

			ray.DrawText("Drip", 20, 20, 20, ray.WHITE)
			ray.DrawText("HP", 230, 78, 20, ray.WHITE)
			ray.DrawText(ray.TextFormat("Score: %d", score), 20, 50, 20, ray.GREEN)
			ray.DrawText(
				ray.TextFormat("Time: %.1f / %.1f", timer, max_time),
				20,
				120,
				20,
				ray.LIGHTGRAY,
			)
			if timer >= max_time {
				win = true
			}

			ray.EndMode2D()
		}
		if win {
			ray.DrawRectangle(0, 0, screenWidth, screenHeight, ray.Fade(ray.BLACK, 0.7))
			if player_health == max_player_health {
				ray.DrawText(
					"PERFECT",
					screenWidth / 2 - 140,
					screenHeight / 2 - 60,
					50,
					ray.GREEN,
				)
			} else {
				ray.DrawText(
					"YOU WIN",
					screenWidth / 2 - 140,
					screenHeight / 2 - 60,
					50,
					ray.GREEN,
				)
			}

			ray.DrawText(
				ray.TextFormat("Score: %d", score),
				screenWidth / 2 - 80,
				screenHeight / 2,
				20,
				ray.WHITE,
			)
			ray.DrawText(
				ray.TextFormat("Time: %.1f s", timer),
				screenWidth / 2 - 80,
				screenHeight / 2 + 30,
				20,
				ray.GRAY,
			)
			ray.DrawText("[R] Restart", screenWidth / 2 - 80, screenHeight / 2 + 80, 20, ray.GREEN)
			ray.DrawText("[Q] Quit", screenWidth / 2 - 80, screenHeight / 2 + 110, 20, ray.RED)

			if ray.IsKeyPressed(.R) {
				player_health = max_player_health
				score = 0
				timer = 0.0
				is_game_over = false
				finalBoss.active = false
				enemy_active = false
				scissor.active = false

				for i: i32 = 0; i < MAX_CIRCLES; i += 1 {
					circles[i].position = {
						cast(f32)ray.GetRandomValue(50, screenWidth - 50),
						cast(f32)ray.GetRandomValue(50, screenHeight - 50),
					}
					circles[i].active = true
					circles[i].respawnTimer = 0
				}

				enemyPos = {100, 100}
			}

			if ray.IsKeyPressed(.Q) {
				ray.CloseWindow()
				return
			}
		}
		if is_game_over {
			ray.DrawRectangle(0, 0, screenWidth, screenHeight, ray.Fade(ray.BLACK, 0.7))
			ray.DrawText("GAME OVER", screenWidth / 2 - 140, screenHeight / 2 - 60, 50, ray.RED)
			ray.DrawText(
				ray.TextFormat("Score: %d", score),
				screenWidth / 2 - 80,
				screenHeight / 2,
				20,
				ray.WHITE,
			)
			ray.DrawText(
				ray.TextFormat("Time: %.1f s", timer),
				screenWidth / 2 - 80,
				screenHeight / 2 + 30,
				20,
				ray.GRAY,
			)
			ray.DrawText("[R] Restart", screenWidth / 2 - 80, screenHeight / 2 + 80, 20, ray.GREEN)
			ray.DrawText("[Q] Quit", screenWidth / 2 - 80, screenHeight / 2 + 110, 20, ray.RED)

			if ray.IsKeyPressed(.R) {
				player_health = max_player_health
				score = 0
				timer = 0.0
				is_game_over = false
				finalBoss.active = false
				enemy_active = false
				scissor.active = false

				for i: i32 = 0; i < MAX_CIRCLES; i += 1 {
					circles[i].position = {
						cast(f32)ray.GetRandomValue(50, screenWidth - 50),
						cast(f32)ray.GetRandomValue(50, screenHeight - 50),
					}
					circles[i].active = true
					circles[i].respawnTimer = 0
				}

				enemyPos = {100, 100}
			}

			if ray.IsKeyPressed(.Q) {
				ray.CloseWindow()
				return
			}
		}

		ray.EndDrawing()
	}
	ray.CloseWindow()
	ray.CloseAudioDevice()
	ray.UnloadSound(slice)
	return
}
