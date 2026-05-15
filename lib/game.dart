import 'dart:math';
import 'package:flame/game.dart';
import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/collisions.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'constants.dart';

class GravitySurfGame extends FlameGame with TapCallbacks, HasCollisionDetection {
  final SharedPreferences prefs;
  GravitySurfGame({required this.prefs});

  late Player player;
  double gameSpeed = GameConstants.baseSpeed;
  double score = 0;
  double highScore = 0;
  int milestone = 0;
  Color primaryColor = GameConstants.neonCyan;
  Color secondaryColor = GameConstants.neonMagenta;

  final Random _random = Random();
  double _spawnTimer = 0;
  double _shakeTimer = 0;

  @override
  Color backgroundColor() => GameConstants.bgDeep;

  @override
  Future<void> onLoad() async {
    highScore = prefs.getDouble('highscore') ?? 0;
    player = Player();
    add(player);
    add(ScreenHitbox());
  }

  @override
  void render(Canvas canvas) {
    if (_shakeTimer > 0) {
      final dx = (_random.nextDouble() - 0.5) * 20;
      final dy = (_random.nextDouble() - 0.5) * 20;
      canvas.save();
      canvas.translate(dx, dy);
      super.render(canvas);
      canvas.restore();
    } else {
      super.render(canvas);
    }
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (_shakeTimer > 0) {
      _shakeTimer -= dt;
    }
    if (player.isDead) return;

    score += (gameSpeed / 100) * dt;
    if (score > highScore) {
      highScore = score;
      prefs.setDouble('highscore', highScore);
    }
    gameSpeed += GameConstants.speedIncrement * dt;

    // Milestone Theme Shift
    int currentMilestone = score ~/ 20;
    if (currentMilestone > milestone) {
      milestone = currentMilestone;
      _shiftColors();
    }

    // Spawn Obstacles
    _spawnTimer += dt;
    double spawnRate = max(0.5, 2.0 - (gameSpeed / 500));
    if (_spawnTimer >= spawnRate) {
      _spawnTimer = 0;
      _addObstacle();
    }
  }

  void _addObstacle() {
    int lane = _random.nextInt(3);
    bool isPipe = _random.nextDouble() > 0.6;
    bool isCollectible = _random.nextDouble() > 0.8;

    if (isCollectible) {
      add(Collectible(lane: lane));
    }

    if (isPipe) {
      add(PipeObstacle());
    } else {
      int obsLane = isCollectible ? (lane + 1) % 3 : lane;
      add(BusObstacle(lane: obsLane));
    }
  }

  void _shiftColors() {
    final theme = GameConstants.themes[milestone % GameConstants.themes.length];
    primaryColor = theme['primary']!;
    secondaryColor = theme['secondary']!;
    player.paint.color = primaryColor;
  }

  @override
  void onTapDown(TapDownEvent event) {
    player.flap();
  }

  void onSwipe(int direction) {
    player.moveLane(direction);
  }

  void gameOver() {
    if (player.isDead) return;
    player.isDead = true;
    _shakeTimer = 0.5;
    Future.delayed(const Duration(milliseconds: 500), () {
      pauseEngine();
      overlays.add('GameOver');
    });
  }

  void reset() {
    score = 0;
    milestone = 0;
    gameSpeed = GameConstants.baseSpeed;
    _shiftColors();
    player.reset();
    children.whereType<Obstacle>().forEach((o) => o.removeFromParent());
    children.whereType<Collectible>().forEach((c) => c.removeFromParent());
    resumeEngine();
    overlays.remove('GameOver');
  }
}

class Player extends RectangleComponent with CollisionCallbacks, HasGameRef<GravitySurfGame> {
  double vy = 0;
  int lane = 1;
  double targetX = 0;
  bool isDead = false;

  Player() : super(
    size: Vector2(30, 30),
    anchor: Anchor.center,
    paint: Paint()..color = GameConstants.neonCyan,
  );

  @override
  Future<void> onLoad() async {
    reset();
    add(RectangleHitbox());
  }

  void reset() {
    isDead = false;
    lane = 1;
    x = gameRef.size.x / 2;
    y = gameRef.size.y / 2;
    targetX = laneToX(lane);
    vy = 0;
  }

  double laneToX(int l) {
    double centerX = gameRef.size.x / 2;
    return centerX + GameConstants.lanes[l];
  }

  void moveLane(int dir) {
    if (isDead) return;
    int nextLane = (lane + dir).clamp(0, 2);
    if (nextLane != lane) {
      lane = nextLane;
      targetX = laneToX(lane);
    }
  }

  void flap() {
    if (isDead) return;
    vy = GameConstants.flapForce;
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (isDead) return;

    // Vertial Physics
    vy += GameConstants.gravity * dt;
    y += vy * dt;

    // Bounds
    if (y < 0) {
      y = 0;
      vy = 0;
    }
    double groundY = gameRef.size.y - 100;
    if (y > groundY) {
      y = groundY;
      vy = 0;
    }

    // Lane Transition
    x += (targetX - x) * 0.15;
  }

  @override
  void onCollision(Set<Vector2> intersectionPoints, PositionComponent other) {
    super.onCollision(intersectionPoints, other);
    if (other is Obstacle) {
      gameRef.gameOver();
    } else if (other is Collectible) {
      gameRef.score += 50;
      other.removeFromParent();
    }
  }
}

abstract class Obstacle extends RectangleComponent with HasGameRef<GravitySurfGame> {
  @override
  void update(double dt) {
    super.update(dt);
    y -= gameRef.gameSpeed * dt;
    if (y < -200) removeFromParent();
  }
}

class BusObstacle extends Obstacle {
  final int lane;

  BusObstacle({required this.lane}) {
    size = Vector2(80, 120);
    anchor = Anchor.center;
    paint = Paint()..color = Colors.transparent; // Will draw in render
  }

  @override
  Future<void> onLoad() async {
    double centerX = gameRef.size.x / 2;
    x = centerX + GameConstants.lanes[lane];
    y = gameRef.size.y + 100;
    add(RectangleHitbox());
  }

  @override
  void render(Canvas canvas) {
    final p = Paint()
      ..color = gameRef.secondaryColor
      ..maskFilter = const MaskFilter.blur(BlurStyle.outer, 5);
    canvas.drawRect(size.toRect(), p);
    canvas.drawRect(size.toRect(), Paint()..color = gameRef.secondaryColor);
    
    // Windows
    final winPaint = Paint()..color = Colors.white.withOpacity(0.3);
    canvas.drawRect(Rect.fromLTWH(5, 10, size.x - 10, 20), winPaint);
    canvas.drawRect(Rect.fromLTWH(5, 40, size.x - 10, 20), winPaint);
  }
}

class PipeObstacle extends Obstacle {
  late double gapY;
  final double gapH = 160;

  PipeObstacle() {
    anchor = Anchor.topLeft;
  }

  @override
  Future<void> onLoad() async {
    size = Vector2(gameRef.size.x, 20); // Marker size
    x = 0;
    y = gameRef.size.y + 100;
    gapY = 100 + Random().nextDouble() * (gameRef.size.y - 400);
    
    // Add hitboxes for top and bottom parts
    add(RectangleHitbox(
      position: Vector2(0, 0),
      size: Vector2(gameRef.size.x, gapY),
    ));
    add(RectangleHitbox(
      position: Vector2(0, gapY + gapH),
      size: Vector2(gameRef.size.x, gameRef.size.y),
    ));
  }

  @override
  void render(Canvas canvas) {
    final p = Paint()
      ..color = gameRef.secondaryColor
      ..maskFilter = const MaskFilter.blur(BlurStyle.outer, 5);

    // Top part
    Rect top = Rect.fromLTWH(0, 0, gameRef.size.x, gapY);
    canvas.drawRect(top, p);
    canvas.drawRect(top, Paint()..color = gameRef.secondaryColor);

    // Bottom part
    Rect bottom = Rect.fromLTWH(0, gapY + gapH, gameRef.size.x, gameRef.size.y);
    canvas.drawRect(bottom, p);
    canvas.drawRect(bottom, Paint()..color = gameRef.secondaryColor);

    // Neon Edges
    final edgePaint = Paint()
      ..color = gameRef.primaryColor
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke;
    canvas.drawLine(Offset(0, gapY), Offset(gameRef.size.x, gapY), edgePaint);
    canvas.drawLine(Offset(0, gapY + gapH), Offset(gameRef.size.x, gapY + gapH), edgePaint);
  }
}

class Collectible extends CircleComponent with HasGameRef<GravitySurfGame>, CollisionCallbacks {
  final int lane;

  Collectible({required this.lane}) : super(
    radius: 15,
    anchor: Anchor.center,
  );

  @override
  Future<void> onLoad() async {
    paint = Paint()..color = Colors.yellowAccent..maskFilter = const MaskFilter.blur(BlurStyle.outer, 5);
    double centerX = gameRef.size.x / 2;
    x = centerX + GameConstants.lanes[lane];
    y = gameRef.size.y + 100;
    add(CircleHitbox());
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (gameRef.player.isDead) return;
    y -= gameRef.gameSpeed * dt;
    if (y < -200) removeFromParent();
  }

  @override
  void render(Canvas canvas) {
    super.render(canvas);
    canvas.drawCircle(Offset(radius, radius), radius, Paint()..color = Colors.white);
  }
}

