package design.reallife.darkworld;

import com.badlogic.gdx.ApplicationAdapter;
import com.badlogic.gdx.Gdx;
import com.badlogic.gdx.Preferences;
import com.badlogic.gdx.graphics.Color;
import com.badlogic.gdx.graphics.GL20;
import com.badlogic.gdx.graphics.OrthographicCamera;
import com.badlogic.gdx.graphics.Pixmap;
import com.badlogic.gdx.graphics.Texture;
import com.badlogic.gdx.graphics.g2d.BitmapFont;
import com.badlogic.gdx.graphics.g2d.SpriteBatch;
import com.badlogic.gdx.input.GestureDetector;
import com.badlogic.gdx.input.GestureDetector.GestureAdapter;
import com.badlogic.gdx.math.MathUtils;
import com.badlogic.gdx.math.Vector2;
import com.badlogic.gdx.math.Vector3;
import com.badlogic.gdx.utils.Array;

/**
 * Dark World — versão 2D do porte libGDX (top-down, leve para Android).
 * Reúne joystick virtual, combate, ondas, níveis e save em uma tela única,
 * com texturas geradas por código (nenhum asset externo necessário).
 */
public class DarkWorldGame2D extends ApplicationAdapter {
    private static final float WORLD_HALF = 60f;
    private static final float VIEW_HEIGHT = 34f;
    private static final float HERO_SPEED = 9f;
    private static final int SWORD_DAMAGE = 25;
    private static final float SWORD_COOLDOWN = 0.4f;
    private static final float SWORD_RANGE = 2.4f;
    private static final float TAP_TARGET_RADIUS = 2.2f;
    private static final float JOYSTICK_MAX_PIXELS = 90f;
    private static final float JOYSTICK_DEADZONE = 12f;
    private static final int DEFEATS_PER_LEVEL = 5;
    private static final int LEVEL_HP_BONUS = 20;
    private static final float WAVE_RESPAWN_DELAY = 4f;
    private static final String SAVE_NAME = "dark-world-port-2d-save";
    private static final float[][] ENEMY_SPAWN_SPOTS = {{10f, 6f}, {-14f, 8f}, {6f, -16f}, {-9f, -11f}, {18f, -4f}, {-20f, -3f}};

    private OrthographicCamera camera;
    private SpriteBatch batch;
    private BitmapFont hudFont;
    private Texture groundTexture;
    private Texture heroTexture;
    private Texture enemyTexture;
    private Texture slashTexture;

    private final Vector2 heroPosition = new Vector2(0f, 0f);
    private final Vector2 moveTarget = new Vector2(0f, 0f);
    private final Vector2 joystickOrigin = new Vector2();
    private final Vector2 joystickDirection = new Vector2();
    private final Vector3 unprojectPoint = new Vector3();
    private final Array<Enemy2D> enemies = new Array<>();
    private final Array<SpawnPoint> spawnPoints = new Array<>();

    private boolean joystickActive = false;
    private boolean heroFallen = false;
    private float swordCooldown = 0f;
    private float slashTimer = 0f;
    private float hurtFlashTimer = 0f;
    private float waveRespawnTimer = -1f;
    private int heroHp = 100;
    private int heroMaxHp = 100;
    private int heroLevel = 1;
    private int defeatedCount = 0;
    private int waveCount = 0;
    private String hudMessage = "DARK WORLD 2D \u2022 polegar esquerdo: andar \u2022 toque direito: golpear";

    private static class Enemy2D {
        final Vector2 position = new Vector2();
        final Vector2 spawn = new Vector2();
        float hp = 60f;
        float maxHp = 60f;
        boolean dead = false;
        float flashTimer = 0f;
        float attackTimer = 0f;
    }

    private static class SpawnPoint {
        final float x;
        final float y;

        SpawnPoint(float x, float y) {
            this.x = x;
            this.y = y;
        }
    }

    @Override
    public void create() {
        batch = new SpriteBatch();
        hudFont = new BitmapFont();
        hudFont.setColor(new Color(0.85f, 0.72f, 0.49f, 1f));
        camera = new OrthographicCamera(VIEW_HEIGHT * aspectRatio(), VIEW_HEIGHT);
        camera.position.set(0f, 0f, 0f);
        camera.update();

        groundTexture = makeGroundTexture();
        heroTexture = makeCircleTexture(new Color(0.55f, 0.42f, 0.31f, 1f));
        enemyTexture = makeCircleTexture(new Color(0.3f, 0.18f, 0.34f, 1f));
        slashTexture = makeSlashTexture();

        for (float[] spot : ENEMY_SPAWN_SPOTS) {
            spawnPoints.add(new SpawnPoint(spot[0], spot[1]));
            Enemy2D enemy = new Enemy2D();
            enemy.position.set(spot[0], spot[1]);
            enemy.spawn.set(spot[0], spot[1]);
            enemies.add(enemy);
        }
        loadProgress();

        Gdx.input.setInputProcessor(new GestureDetector(new GestureAdapter() {
            @Override
            public boolean touchDown(float x, float y, int pointer, int button) {
                if (x < Gdx.graphics.getWidth() / 3f) {
                    joystickActive = true;
                    joystickOrigin.set(x, y);
                    joystickDirection.set(0f, 0f);
                } else {
                    handleTap(x, y);
                }
                return true;
            }

            @Override
            public boolean pan(float x, float y, float deltaX, float deltaY) {
                if (joystickActive) {
                    updateJoystick(x, y);
                } else {
                    setMoveTargetFromScreen(x, y);
                }
                return true;
            }

            @Override
            public boolean panStop(float x, float y, int pointer, int button) {
                joystickActive = false;
                joystickDirection.set(0f, 0f);
                return true;
            }
        }));
    }

    private float aspectRatio() {
        return (float) Gdx.graphics.getWidth() / (float) Gdx.graphics.getHeight();
    }

    private Texture makeGroundTexture() {
        Pixmap pixmap = new Pixmap(64, 64, Pixmap.Format.RGBA8888);
        pixmap.setColor(new Color(0.23f, 0.33f, 0.19f, 1f));
        pixmap.fill();
        for (int i = 0; i < 90; i++) {
            float shade = MathUtils.random(0.75f, 1.15f);
            pixmap.setColor(0.23f * shade, 0.33f * shade, 0.19f * shade, 1f);
            pixmap.drawCircle(MathUtils.random(63), MathUtils.random(63), MathUtils.random(1, 3));
        }
        Texture texture = new Texture(pixmap);
        pixmap.dispose();
        return texture;
    }

    private Texture makeCircleTexture(Color color) {
        Pixmap pixmap = new Pixmap(32, 32, Pixmap.Format.RGBA8888);
        pixmap.setColor(color);
        pixmap.fillCircle(16, 16, 14);
        pixmap.setColor(color.r * 0.6f, color.g * 0.6f, color.b * 0.6f, 1f);
        pixmap.drawCircle(16, 16, 14);
        Texture texture = new Texture(pixmap);
        pixmap.dispose();
        return texture;
    }

    private Texture makeSlashTexture() {
        Pixmap pixmap = new Pixmap(16, 16, Pixmap.Format.RGBA8888);
        pixmap.setColor(1f, 0.95f, 0.8f, 0.9f);
        pixmap.fillRectangle(0, 7, 16, 2);
        Texture texture = new Texture(pixmap);
        pixmap.dispose();
        return texture;
    }

    private void handleTap(float screenX, float screenY) {
        if (heroFallen) {
            respawnHero();
            return;
        }
        unprojectPoint.set(screenX, screenY, 0f);
        camera.unproject(unprojectPoint);
        Enemy2D tapped = nearestEnemyAt(unprojectPoint.x, unprojectPoint.y, TAP_TARGET_RADIUS);
        if (tapped == null) {
            moveTarget.set(clampToWorld(unprojectPoint.x), clampToWorld(unprojectPoint.y));
            return;
        }
        attackEnemy(tapped);
    }

    private float clampToWorld(float value) {
        return Math.max(-WORLD_HALF, Math.min(WORLD_HALF, value));
    }

    private void attackEnemy(Enemy2D target) {
        if (swordCooldown > 0f) {
            return;
        }
        float distance = target.position.dst(heroPosition);
        if (distance > SWORD_RANGE) {
            moveTarget.set(clampToWorld(target.position.x), clampToWorld(target.position.y));
            hudMessage = "Aproxime-se para golpear!";
            return;
        }
        target.hp -= SWORD_DAMAGE;
        target.flashTimer = 0.18f;
        swordCooldown = SWORD_COOLDOWN;
        slashTimer = 0.12f;
        if (target.hp <= 0f) {
            target.dead = true;
            defeatedCount++;
            checkLevelUp();
            hudMessage = "Criatura corrompida derrotada! Total: " + defeatedCount;
            saveProgress();
        } else {
            hudMessage = "Golpe de espada! Vida do inimigo: " + (int) Math.max(0, target.hp) + "/" + (int) target.maxHp;
        }
    }

    private void checkLevelUp() {
        if (defeatedCount % DEFEATS_PER_LEVEL != 0) {
            return;
        }
        heroLevel++;
        heroMaxHp += LEVEL_HP_BONUS;
        heroHp = heroMaxHp;
        hudMessage = "TOBI SUBIU DE N\u00cdVEL! N\u00edvel " + heroLevel + " \u2022 Vida m\u00e1xima: " + heroMaxHp;
    }

    private Enemy2D nearestEnemyAt(float x, float y, float radius) {
        Enemy2D nearest = null;
        float nearestDistance = radius;
        for (Enemy2D enemy : enemies) {
            if (enemy.dead) {
                continue;
            }
            float distance = enemy.position.dst(x, y);
            if (distance < nearestDistance) {
                nearestDistance = distance;
                nearest = enemy;
            }
        }
        return nearest;
    }

    private void updateJoystick(float screenX, float screenY) {
        float deltaX = screenX - joystickOrigin.x;
        float deltaY = screenY - joystickOrigin.y;
        if (Math.abs(deltaX) < JOYSTICK_DEADZONE && Math.abs(deltaY) < JOYSTICK_DEADZONE) {
            joystickDirection.set(0f, 0f);
            return;
        }
        Vector2 direction = new Vector2(deltaX, deltaY);
        if (direction.len() > JOYSTICK_MAX_PIXELS) {
            direction.nor().scl(JOYSTICK_MAX_PIXELS);
        }
        joystickDirection.set(direction);
    }

    private void setMoveTargetFromScreen(float screenX, float screenY) {
        if (heroFallen) {
            return;
        }
        unprojectPoint.set(screenX, screenY, 0f);
        camera.unproject(unprojectPoint);
        moveTarget.set(clampToWorld(unprojectPoint.x), clampToWorld(unprojectPoint.y));
    }

    private void respawnHero() {
        heroFallen = false;
        heroHp = heroMaxHp;
        heroPosition.set(0f, 0f);
        moveTarget.set(heroPosition);
        hudMessage = "Tobi renasceu! A lenda continua.";
        saveProgress();
    }

    private void updateWaveRespawn(float delta) {
        if (waveRespawnTimer < 0f) {
            boolean anyAlive = false;
            for (Enemy2D enemy : enemies) {
                if (!enemy.dead) {
                    anyAlive = true;
                    break;
                }
            }
            if (!anyAlive && defeatedCount > 0) {
                waveRespawnTimer = WAVE_RESPAWN_DELAY;
                hudMessage = "Mapa limpo! Pr\u00f3xima onda chegando...";
            }
            return;
        }
        waveRespawnTimer -= delta;
        if (waveRespawnTimer > 0f) {
            return;
        }
        waveRespawnTimer = -1f;
        waveCount++;
        for (int i = 0; i < enemies.size; i++) {
            Enemy2D enemy = enemies.get(i);
            enemy.dead = false;
            enemy.hp = enemy.maxHp;
            enemy.position.set(spawnPoints.get(i).x, spawnPoints.get(i).y);
        }
        hudMessage = "ONDA " + (waveCount + 1) + " CHEGOU! Inimigos mais fortes est\u00e3o por vir.";
        saveProgress();
    }

    private void saveProgress() {
        Preferences save = Gdx.app.getPreferences(SAVE_NAME);
        save.putInteger("hero_hp", heroHp);
        save.putInteger("hero_max_hp", heroMaxHp);
        save.putFloat("hero_x", heroPosition.x);
        save.putFloat("hero_y", heroPosition.y);
        save.putBoolean("hero_fallen", heroFallen);
        save.putInteger("hero_level", heroLevel);
        save.putInteger("defeated_count", defeatedCount);
        save.putInteger("wave_count", waveCount);
        save.putBoolean("exists", true);
        save.flush();
    }

    private void loadProgress() {
        Preferences save = Gdx.app.getPreferences(SAVE_NAME);
        if (!save.getBoolean("exists", false)) {
            return;
        }
        heroMaxHp = Math.max(100, Math.min(100 + 50 * LEVEL_HP_BONUS, save.getInteger("hero_max_hp", 100)));
        heroHp = Math.max(1, Math.min(heroMaxHp, save.getInteger("hero_hp", heroMaxHp)));
        heroFallen = save.getBoolean("hero_fallen", false);
        heroPosition.set(clampToWorld(save.getFloat("hero_x", 0f)), clampToWorld(save.getFloat("hero_y", 0f)));
        moveTarget.set(heroPosition);
        heroLevel = Math.max(1, save.getInteger("hero_level", 1));
        defeatedCount = Math.max(0, save.getInteger("defeated_count", 0));
        waveCount = Math.max(0, save.getInteger("wave_count", 0));
        hudMessage = "Progresso retomado \u2022 derrotados: " + defeatedCount;
    }

    @Override
    public void render() {
        float delta = Gdx.graphics.getDeltaTime();
        if (swordCooldown > 0f) {
            swordCooldown = Math.max(0f, swordCooldown - delta);
        }
        if (slashTimer > 0f) {
            slashTimer = Math.max(0f, slashTimer - delta);
        }
        if (hurtFlashTimer > 0f) {
            hurtFlashTimer = Math.max(0f, hurtFlashTimer - delta);
        }
        if (!heroFallen) {
            moveHero(delta);
        }
        updateEnemies(delta);
        updateWaveRespawn(delta);
        camera.position.set(heroPosition.x, heroPosition.y, 0f);
        camera.update();

        Gdx.gl.glClearColor(0.09f, 0.08f, 0.12f, 1f);
        Gdx.gl.glClear(GL20.GL_COLOR_BUFFER_BIT);
        batch.setProjectionMatrix(camera.combined);
        batch.begin();
        float groundSize = WORLD_HALF * 2f;
        batch.draw(groundTexture, -WORLD_HALF, -WORLD_HALF, groundSize, groundSize);
        for (Enemy2D enemy : enemies) {
            if (enemy.dead) {
                continue;
            }
            if (enemy.flashTimer > 0f) {
                batch.setColor(1f, 0.25f, 0.25f, 1f);
            }
            batch.draw(enemyTexture, enemy.position.x - 1f, enemy.position.y - 1f, 2f, 2f);
            batch.setColor(Color.WHITE);
        }
        if (slashTimer > 0f) {
            batch.draw(slashTexture, heroPosition.x - 0.4f, heroPosition.y + 0.8f, 0.8f, 0.4f);
        }
        if (heroFallen) {
            batch.setColor(0.4f, 0.15f, 0.15f, 1f);
        } else if (hurtFlashTimer > 0f) {
            batch.setColor(1f, 0.35f, 0.3f, 1f);
        }
        batch.draw(heroTexture, heroPosition.x - 1.1f, heroPosition.y - 1.1f, 2.2f, 2.2f);
        batch.setColor(Color.WHITE);
        batch.end();

        batch.getProjectionMatrix().idt();
        batch.begin();
        String hpLine = heroFallen ? "TOBI CAIU \u2014 toque para renascer"
            : "Vida de Tobi: " + heroHp + "/" + heroMaxHp + " \u2022 N\u00edvel " + heroLevel
            + " \u2022 Onda " + (waveCount + 1);
        hudFont.draw(batch, hpLine, 24f, Gdx.graphics.getHeight() - 24f);
        hudFont.draw(batch, hudMessage, 24f, Gdx.graphics.getHeight() - 48f);
        hudFont.draw(batch, "DARK WORLD \u2022 polegar esquerdo: andar \u2022 toque direito: golpear", 24f, 24f);
        if (joystickActive) {
            hudFont.draw(batch, "(", joystickOrigin.x + joystickDirection.x - 12f,
                Gdx.graphics.getHeight() - joystickOrigin.y + joystickDirection.y + 12f);
        }
        batch.end();
    }

    private void moveHero(float delta) {
        if (joystickActive && joystickDirection.len2() > 0.001f) {
            heroPosition.add(joystickDirection.nor().scl(HERO_SPEED * delta));
        } else {
            Vector2 walkDelta = new Vector2(moveTarget).sub(heroPosition);
            if (walkDelta.len() > 0.2f) {
                heroPosition.add(walkDelta.nor().scl(Math.min(HERO_SPEED * delta, walkDelta.len())));
            }
        }
        heroPosition.x = clampToWorld(heroPosition.x);
        heroPosition.y = clampToWorld(heroPosition.y);
    }

    private void updateEnemies(float delta) {
        if (heroFallen) {
            return;
        }
        for (Enemy2D enemy : enemies) {
            if (enemy.flashTimer > 0f) {
                enemy.flashTimer = Math.max(0f, enemy.flashTimer - delta);
            }
            if (enemy.dead) {
                continue;
            }
            Vector2 toHero = new Vector2(heroPosition).sub(enemy.position);
            if (toHero.len() > 1.9f) {
                if (toHero.len() < 18f) {
                    enemy.position.add(toHero.nor().scl(3.2f * delta));
                }
            } else if (enemy.attackTimer <= 0f) {
                heroHp = Math.max(0, heroHp - 8);
                hurtFlashTimer = 0.18f;
                enemy.attackTimer = 1.2f;
                if (heroHp == 0) {
                    heroFallen = true;
                    hudMessage = "TOBI CAIU \u2014 toque para renascer";
                }
            }
            if (enemy.attackTimer > 0f) {
                enemy.attackTimer = Math.max(0f, enemy.attackTimer - delta);
            }
        }
    }

    @Override
    public void resize(int width, int height) {
        camera.viewportWidth = VIEW_HEIGHT * ((float) width / (float) height);
        camera.viewportHeight = VIEW_HEIGHT;
        camera.update();
    }

    @Override
    public void pause() {
        saveProgress();
    }

    @Override
    public void dispose() {
        saveProgress();
        batch.dispose();
        hudFont.dispose();
        groundTexture.dispose();
        heroTexture.dispose();
        enemyTexture.dispose();
        slashTexture.dispose();
    }
}
