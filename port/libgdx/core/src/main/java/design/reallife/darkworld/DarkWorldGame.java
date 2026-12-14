package design.reallife.darkworld;

import com.badlogic.gdx.ApplicationAdapter;
import com.badlogic.gdx.Gdx;
import com.badlogic.gdx.Preferences;
import com.badlogic.gdx.graphics.Color;
import com.badlogic.gdx.graphics.GL20;
import com.badlogic.gdx.graphics.PerspectiveCamera;
import com.badlogic.gdx.graphics.VertexAttributes.Usage;
import com.badlogic.gdx.graphics.g2d.BitmapFont;
import com.badlogic.gdx.graphics.g2d.SpriteBatch;
import com.badlogic.gdx.graphics.g3d.Environment;
import com.badlogic.gdx.graphics.g3d.Material;
import com.badlogic.gdx.graphics.g3d.Model;
import com.badlogic.gdx.graphics.g3d.ModelBatch;
import com.badlogic.gdx.graphics.g3d.ModelInstance;
import com.badlogic.gdx.graphics.g3d.attributes.ColorAttribute;
import com.badlogic.gdx.graphics.g3d.environment.DirectionalLight;
import com.badlogic.gdx.graphics.g3d.utils.ModelBuilder;
import com.badlogic.gdx.input.GestureDetector;
import com.badlogic.gdx.input.GestureDetector.GestureAdapter;
import com.badlogic.gdx.math.Intersector;
import com.badlogic.gdx.math.Plane;
import com.badlogic.gdx.math.Vector2;
import com.badlogic.gdx.math.Vector3;
import com.badlogic.gdx.math.collision.Ray;
import com.badlogic.gdx.utils.Array;

/**
 * Dark World — fatia de combate em libGDX (fase 3 do plano de porte).
 * Herói com vida e golpe de espada no toque; inimigos perseguem, atacam
 * e morrem. Base para portar os sistemas do jogo original em Godot.
 */
public class DarkWorldGame extends ApplicationAdapter {
    private static final float GROUND_HALF = 60f;
    private static final float HERO_SPEED = 9f;
    private static final int SWORD_DAMAGE = 25;
    private static final float SWORD_COOLDOWN = 0.4f;
    private static final float SWORD_RANGE = 2.4f;
    private static final String SAVE_NAME = "dark-world-port-save";
    private static final float JOYSTICK_MAX_PIXELS = 90f;
    private static final float JOYSTICK_DEADZONE = 12f;
    private static final int DEFEATS_PER_LEVEL = 5;
    private static final int LEVEL_HP_BONUS = 20;
    private static final float WAVE_ENEMY_HP_BONUS = 15f;
    private static final int WAVE_ENEMY_DAMAGE_BONUS = 2;
    private static final float WAVE_RESPAWN_DELAY = 4f;
    private static final int POTION_COST = 5;
    private static final int POTION_HEAL = 30;
    private static final int MAX_POTIONS = 3;
    private static final float[][] ENEMY_SPAWN_SPOTS = {{10f, 6f}, {-14f, 8f}, {6f, -16f}, {-9f, -11f}, {18f, -4f}, {-20f, -3f}};
    private static final String[] ENEMY_TYPES = {"Goblin", "Corrompido", "Goblin", "Corrompido", "Guardião", "Corrompido"};

    private PerspectiveCamera camera;
    private ModelBatch modelBatch;
    private Environment environment;
    private Model groundModel;
    private Model heroModel;
    private Model goblinModel;
    private Model corruptedModel;
    private Model guardianModel;
    private Model demonGoblinModel;
    private Model demonCorruptedModel;
    private Model demonGuardianModel;
    private ModelInstance ground;
    private final Array<PortEnemy> enemies = new Array<>();
    private PortHero hero;
    private final Vector3 moveTarget = new Vector3();
    private final Vector3 touchPoint = new Vector3();
    private final Plane groundPlane = new Plane(new Vector3(0f, 1f, 0f), 0f);
    private SpriteBatch hudBatch;
    private BitmapFont hudFont;
    private String hudMessage = "DARK WORLD \u2014 PORTE libGDX \u2022 toque no ch\u00e3o para andar, toque num inimigo para golpear";
    private float swordCooldown = 0f;
    private int defeatedCount = 0;
    private int heroLevel = 1;
    private int waveCount = 0;
    private int soulFragments = 0;
    private int potionCount = 0;
    private boolean breuAwakened = false;
    private boolean breuDefeated = false;
    private boolean demoninhoEnabled = false;
    private boolean demoninhoUnlocked = false;
    private float waveRespawnTimer = -1f;
    private final Vector2 joystickOrigin = new Vector2();
    private final Vector2 joystickDirection = new Vector2();
    private boolean joystickActive = false;

    @Override
    public void create() {
        modelBatch = new ModelBatch();
        environment = new Environment();
        environment.set(new ColorAttribute(ColorAttribute.AmbientLight, 0.45f, 0.44f, 0.5f, 1f));
        environment.add(new DirectionalLight().set(0.85f, 0.78f, 0.65f, -0.4f, -0.8f, -0.3f));

        camera = new PerspectiveCamera(62f, Gdx.graphics.getWidth(), Gdx.graphics.getHeight());
        camera.near = 0.5f;
        camera.far = 300f;
        camera.position.set(0f, 12f, 14f);
        camera.lookAt(0f, 1f, 0f);
        camera.update();

        ModelBuilder builder = new ModelBuilder();
        groundModel = builder.createBox(GROUND_HALF * 2f, 0.5f, GROUND_HALF * 2f,
            new Material(ColorAttribute.createDiffuse(new Color(0.23f, 0.33f, 0.19f, 1f))),
            Usage.Position | Usage.Normal);
        ground = new ModelInstance(groundModel);
        ground.transform.setTranslation(0f, -0.25f, 0f);

        heroModel = PortModels.loadOrBox("models/hero_knight.glb", builder, new Color(0.55f, 0.42f, 0.31f, 1f), 1.6f);
        hero = new PortHero(heroModel);
        moveTarget.set(hero.position);

        // Modo Demoninho: flags vêm do save antes de qualquer spawn (aditivo).
        demoninhoUnlocked = Gdx.app.getPreferences(SAVE_NAME).getBoolean("demoninho_unlocked", false);
        demoninhoEnabled = demoninhoUnlocked
            && Gdx.app.getPreferences(SAVE_NAME).getBoolean("demoninho_enabled", false);

        goblinModel = PortModels.loadOrBox("models/crab_river.glb", builder, enemyColorFor("Goblin"), 1.0f);
        corruptedModel = PortModels.loadOrBox("models/wraith_drowned.glb", builder, enemyColorFor("Corrompido"), 1.2f);
        guardianModel = PortModels.loadOrBox("models/guardian_stag.glb", builder, enemyColorFor("Guardião"), 1.6f);
        if (demoninhoEnabled) {
            demonGoblinModel = PortModels.loadOrBox(PortDemoninho.MODEL_GOBLIN, builder, enemyColorFor("Goblin"), 1.0f);
            demonCorruptedModel = PortModels.loadOrBox(PortDemoninho.MODEL_CORROMPIDO, builder, enemyColorFor("Corrompido"), 1.2f);
            demonGuardianModel = PortModels.loadOrBox(PortDemoninho.MODEL_GUARDIAO, builder, enemyColorFor("Guardião"), 1.6f);
        }
        for (int i = 0; i < ENEMY_SPAWN_SPOTS.length; i++) {
            String type = ENEMY_TYPES[i];
            enemies.add(new PortEnemy(enemyModelFor(type), ENEMY_SPAWN_SPOTS[i][0], ENEMY_SPAWN_SPOTS[i][1],
                type, enemyTargetHeightFor(type), enemySpawnSpeedFor(type),
                enemySpawnHpFor(type), enemySpawnDamageFor(type)));
        }
        loadProgress();
        if (demoninhoEnabled) {
            hudMessage = PortDemoninho.HUD_TITLE + " ATIVO • " + PortDemoninho.HUD_TAGLINE;
        }
        PortIcons.load();
        PortAudio.load();

        hudBatch = new SpriteBatch();
        hudFont = new BitmapFont();
        hudFont.setColor(new Color(0.85f, 0.72f, 0.49f, 1f));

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

    private void handleTap(float screenX, float screenY) {
        if (demoninhoUnlocked && screenX < 300f && screenY < 140f) {
            toggleDemoninho();
            return;
        }
        if (screenX > Gdx.graphics.getWidth() - 260f && screenY > Gdx.graphics.getHeight() - 260f) {
            usePotion();
            return;
        }
        if (hero.fallen) {
            hero.respawn();
            hudMessage = "Tobi renasceu! A lenda continua.";
            saveProgress();
            return;
        }
        Ray pickRay = camera.getPickRay(screenX, screenY);
        if (!Intersector.intersectRayPlane(pickRay, groundPlane, touchPoint)) {
            return;
        }
        PortEnemy tapped = nearestEnemyAt(touchPoint, 2.2f);
        if (tapped != null) {
            attackEnemy(tapped);
        } else {
            setMoveTargetFromScreen(screenX, screenY);
        }
    }

    private void attackEnemy(PortEnemy target) {
        if (swordCooldown > 0f) {
            return;
        }
        if (target.position.dst(hero.position) > SWORD_RANGE) {
            moveTarget.set(target.position.x, hero.position.y, target.position.z);
            hudMessage = "Aproxime-se para golpear!";
            return;
        }
        target.takeDamage(SWORD_DAMAGE);
        PortAudio.play(PortAudio.swordHit);
        swordCooldown = SWORD_COOLDOWN;
        if (target.dead) {
            PortAudio.play(PortAudio.enemyDown);
            defeatedCount++;
            checkLevelUp();
            if (breuAwakened && !breuDefeated && target.elite && waveCount == 10) {
                breuDefeated = true;
                PortAudio.play(PortAudio.victory);
                hudMessage = "BREU FOI DERROTADO! A lenda de Tobi e Breu completa seu ciclo — VITÓRIA!";
            } else {
                hudMessage = "Criatura corrompida derrotada! Total: " + defeatedCount;
            }
            saveProgress();
        } else {
            hudMessage = "Golpe de espada! Vida do inimigo: " + (int) target.hp + "/" + (int) target.maxHp;
        }
    }

    private void usePotion() {
        if (hero.fallen) {
            return;
        }
        if (hero.hp >= hero.maxHp && potionCount >= MAX_POTIONS) {
            hudMessage = "Vida cheia e mochila de poções cheia!";
            return;
        }
        if (potionCount <= 0) {
            if (soulFragments < POTION_COST) {
                hudMessage = "Poção custa " + POTION_COST + " fragmentos — você tem " + soulFragments + ".";
                return;
            }
            soulFragments -= POTION_COST;
            potionCount++;
            PortAudio.play(PortAudio.potionBuy);
            hudMessage = "Poção comprada por " + POTION_COST + " fragmentos!";
        }
        potionCount--;
        hero.hp = Math.min(hero.maxHp, hero.hp + POTION_HEAL);
        PortAudio.play(PortAudio.potionDrink);
        hudMessage = "Tobi bebeu a poção! Vida: " + hero.hp + "/" + hero.maxHp;
        saveProgress();
    }

    private PortEnemy nearestEnemyAt(Vector3 worldPoint, float radius) {
        PortEnemy nearest = null;
        float nearestDistance = radius;
        for (PortEnemy enemy : enemies) {
            if (enemy.dead) {
                continue;
            }
            float distance = enemy.position.dst(worldPoint);
            if (distance < nearestDistance) {
                nearestDistance = distance;
                nearest = enemy;
            }
        }
        return nearest;
    }

    private void updateWaveRespawn(float delta) {
        if (waveRespawnTimer < 0f) {
            boolean anyAlive = false;
            for (PortEnemy enemy : enemies) {
                if (!enemy.dead) {
                    anyAlive = true;
                    break;
                }
            }
            if (!anyAlive && defeatedCount > 0) {
                waveRespawnTimer = WAVE_RESPAWN_DELAY;
                PortAudio.play(PortAudio.waveCleared);
                hudMessage = "Mapa limpo! Próxima onda chegando...";
            }
            return;
        }
        waveRespawnTimer -= delta;
        if (waveRespawnTimer > 0f) {
            return;
        }
        waveRespawnTimer = -1f;
        waveCount++;
        soulFragments += 2 + waveCount;
        boolean eliteWave = waveCount % 5 == 0;
        for (int i = 0; i < enemies.size; i++) {
            PortEnemy enemy = enemies.get(i);
            enemy.maxHp = enemy.baseMaxHp + WAVE_ENEMY_HP_BONUS * waveCount;
            enemy.damage = enemy.baseDamage + WAVE_ENEMY_DAMAGE_BONUS * waveCount;
            if (eliteWave && i == 4) {
                enemy.maxHp += 80f;
                enemy.damage += 8;
                enemy.elite = true;
                if (waveCount == 10) {
                    enemy.maxHp += 300f;
                    enemy.damage += 25;
                    breuAwakened = true;
                    PortAudio.play(PortAudio.breuAwaken);
                }
            }
            enemy.revive(ENEMY_SPAWN_SPOTS[i][0], ENEMY_SPAWN_SPOTS[i][1]);
        }
        if (breuAwakened && waveCount == 10) {
            hudMessage = "BREU DESPERTOU! O senhor das trevas lidera a onda final!";
        } else {
            hudMessage = eliteWave
                ? "ONDA " + (waveCount + 1) + " CHEGOU! UM GUARDIÃO DE ELITE lidera o ataque!"
                : "ONDA " + (waveCount + 1) + " CHEGOU! Goblins velozes e Guardiões corrompidos avançam.";
        }
        hudMessage += " Fragmentos de alma: " + soulFragments;
        saveProgress();
    }

    private void checkLevelUp() {
        if (defeatedCount % DEFEATS_PER_LEVEL != 0) {
            return;
        }
        heroLevel++;
        hero.maxHp += LEVEL_HP_BONUS;
        hero.hp = hero.maxHp;
        hudMessage = "TOBI SUBIU DE NÍVEL! Nível " + heroLevel
            + " • Vida máxima: " + hero.maxHp;
    }

    private Color enemyColorFor(String type) {
        if ("Goblin".equals(type)) {
            return new Color(0.38f, 0.45f, 0.2f, 1f);
        }
        if ("Guardião".equals(type)) {
            return new Color(0.24f, 0.28f, 0.4f, 1f);
        }
        return new Color(0.3f, 0.18f, 0.34f, 1f);
    }

    private float enemyTargetHeightFor(String type) {
        if ("Goblin".equals(type)) {
            return 1.6f;
        }
        if ("Guardião".equals(type)) {
            return 2.8f;
        }
        return 2.0f;
    }

    private float enemySizeFor(String type) {
        if ("Goblin".equals(type)) {
            return 0.9f;
        }
        if ("Guardião".equals(type)) {
            return 1.6f;
        }
        return 1.2f;
    }

    private float enemyChaseSpeedFor(String type) {
        if ("Goblin".equals(type)) {
            return 4.6f;
        }
        if ("Guardião".equals(type)) {
            return 2.2f;
        }
        return 3.2f;
    }

    private float enemyBaseHpFor(String type) {
        if ("Goblin".equals(type)) {
            return 40f;
        }
        if ("Guardião".equals(type)) {
            return 95f;
        }
        return 60f;
    }

    private int enemyBaseDamageFor(String type) {
        if ("Goblin".equals(type)) {
            return 6;
        }
        if ("Guardião".equals(type)) {
            return 13;
        }
        return 8;
    }

    private Model enemyModelFor(String type) {
        if (demoninhoEnabled) {
            if ("Goblin".equals(type)) {
                return demonGoblinModel;
            }
            if ("Guardião".equals(type)) {
                return demonGuardianModel;
            }
            return demonCorruptedModel;
        }
        if ("Goblin".equals(type)) {
            return goblinModel;
        }
        if ("Guardião".equals(type)) {
            return guardianModel;
        }
        return corruptedModel;
    }

    private void toggleDemoninho() {
        demoninhoEnabled = !demoninhoEnabled;
        saveProgress();
        PortAudio.play(PortAudio.uiClick);
        if (demoninhoEnabled) {
            hudMessage = PortDemoninho.HUD_TITLE + " LIGADO! Os demônios chegam na próxima partida. "
                + PortDemoninho.HUD_TAGLINE;
        } else {
            hudMessage = PortDemoninho.HUD_TITLE + " desligado. Os inimigos normais voltam na próxima partida.";
        }
    }

    private float enemySpawnSpeedFor(String type) {
        float speed = enemyChaseSpeedFor(type);
        return demoninhoEnabled ? speed * PortDemoninho.SPEED_MULTIPLIER : speed;
    }

    private float enemySpawnHpFor(String type) {
        float hp = enemyBaseHpFor(type);
        return demoninhoEnabled ? hp + PortDemoninho.HP_BONUS : hp;
    }

    private int enemySpawnDamageFor(String type) {
        int damage = enemyBaseDamageFor(type);
        return demoninhoEnabled ? damage + PortDemoninho.DAMAGE_BONUS : damage;
    }

    private void saveProgress() {
        Preferences save = Gdx.app.getPreferences(SAVE_NAME);
        save.putFloat("hero_hp", (float) hero.hp);
        save.putFloat("hero_x", hero.position.x);
        save.putFloat("hero_z", hero.position.z);
        save.putBoolean("hero_fallen", hero.fallen);
        save.putInteger("defeated_count", defeatedCount);
        save.putInteger("hero_level", heroLevel);
        save.putInteger("hero_max_hp", hero.maxHp);
        save.putInteger("wave_count", waveCount);
        save.putInteger("soul_fragments", soulFragments);
        save.putInteger("potion_count", potionCount);
        save.putBoolean("breu_defeated", breuDefeated);
        save.putBoolean("demoninho_unlocked", demoninhoUnlocked || breuDefeated);
        save.putBoolean("demoninho_enabled", demoninhoEnabled);
        save.putInteger("enemy_count", enemies.size);
        for (int i = 0; i < enemies.size; i++) {
            PortEnemy enemy = enemies.get(i);
            save.putFloat("enemy_" + i + "_x", enemy.position.x);
            save.putFloat("enemy_" + i + "_z", enemy.position.z);
            save.putBoolean("enemy_" + i + "_dead", enemy.dead);
        }
        save.flush();
    }

    private void loadProgress() {
        Preferences save = Gdx.app.getPreferences(SAVE_NAME);
        if (!save.getBoolean("exists", false)) {
            return;
        }
        int savedEnemies = save.getInteger("enemy_count", enemies.size);
        if (savedEnemies != enemies.size) {
            return;
        }
        hero.hp = Math.max(1, (int) save.getFloat("hero_hp", (float) PortHero.MAX_HP));
        hero.fallen = save.getBoolean("hero_fallen", false);
        float heroX = save.getFloat("hero_x", 0f);
        float heroZ = save.getFloat("hero_z", 0f);
        hero.position.set(heroX, hero.position.y, heroZ);
        hero.instance.transform.setTranslation(hero.position);
        moveTarget.set(hero.position);
        defeatedCount = save.getInteger("defeated_count", 0);
        heroLevel = Math.max(1, save.getInteger("hero_level", 1));
        hero.maxHp = Math.max(PortHero.MAX_HP,
            Math.min(PortHero.MAX_HP + 50 * LEVEL_HP_BONUS, save.getInteger("hero_max_hp", PortHero.MAX_HP)));
        hero.hp = Math.min(hero.hp, hero.maxHp);
        waveCount = Math.max(0, save.getInteger("wave_count", 0));
        soulFragments = Math.max(0, save.getInteger("soul_fragments", 0));
        potionCount = Math.max(0, Math.min(MAX_POTIONS, save.getInteger("potion_count", 0)));
        breuDefeated = save.getBoolean("breu_defeated", false);
        demoninhoUnlocked = save.getBoolean("demoninho_unlocked", demoninhoUnlocked) || breuDefeated;
        demoninhoEnabled = demoninhoUnlocked && save.getBoolean("demoninho_enabled", demoninhoEnabled);
        if (breuDefeated) {
            breuAwakened = true;
        }
        for (int i = 0; i < enemies.size; i++) {
            PortEnemy enemy = enemies.get(i);
            enemy.position.set(save.getFloat("enemy_" + i + "_x", enemy.position.x), enemy.position.y,
                save.getFloat("enemy_" + i + "_z", enemy.position.z));
            enemy.instance.transform.setTranslation(enemy.position);
            enemy.dead = save.getBoolean("enemy_" + i + "_dead", false);
        }
        hudMessage = "Progresso retomado \u2022 derrotados: " + defeatedCount;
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

    private void applyJoystickMovement(float delta) {
        if (!joystickActive || joystickDirection.len2() < 0.001f) {
            return;
        }
        Vector3 forward = new Vector3(joystickDirection.x, 0f, joystickDirection.y).nor();
        float step = HERO_SPEED * delta * Math.min(1f, joystickDirection.len() / JOYSTICK_MAX_PIXELS);
        hero.position.add(forward.scl(step));
        hero.position.x = Math.max(-GROUND_HALF, Math.min(GROUND_HALF, hero.position.x));
        hero.position.z = Math.max(-GROUND_HALF, Math.min(GROUND_HALF, hero.position.z));
        hero.instance.transform.setTranslation(hero.position);
        moveTarget.set(hero.position);
    }

    private void setMoveTargetFromScreen(float screenX, float screenY) {
        if (hero.fallen) {
            return;
        }
        Ray pickRay = camera.getPickRay(screenX, screenY);
        if (Intersector.intersectRayPlane(pickRay, groundPlane, touchPoint)) {
            float clampedX = Math.max(-GROUND_HALF, Math.min(GROUND_HALF, touchPoint.x));
            float clampedZ = Math.max(-GROUND_HALF, Math.min(GROUND_HALF, touchPoint.z));
            moveTarget.set(clampedX, hero.position.y, clampedZ);
        }
    }

    @Override
    public void render() {
        float delta = Gdx.graphics.getDeltaTime();
        if (swordCooldown > 0f) {
            swordCooldown = Math.max(0f, swordCooldown - delta);
        }
        hero.update(delta);
        if (!hero.fallen) {
            applyJoystickMovement(delta);
            Vector3 walkDelta = new Vector3(moveTarget).sub(hero.position);
            walkDelta.y = 0f;
            if (walkDelta.len() > 0.2f) {
                walkDelta.nor().scl(Math.min(HERO_SPEED * delta, walkDelta.len()));
                hero.position.add(walkDelta);
                hero.instance.transform.setTranslation(hero.position);
            }
        }
        for (PortEnemy enemy : enemies) {
            enemy.update(delta, hero.position, hero);
        }
        updateWaveRespawn(delta);

        camera.position.set(hero.position.x, 12f, hero.position.z + 14f);
        camera.lookAt(hero.position);
        camera.update();

        Gdx.gl.glViewport(0, 0, Gdx.graphics.getWidth(), Gdx.graphics.getHeight());
        Gdx.gl.glClearColor(0.09f, 0.08f, 0.12f, 1f);
        Gdx.gl.glClear(GL20.GL_COLOR_BUFFER_BIT | GL20.GL_DEPTH_BUFFER_BIT);

        modelBatch.begin(camera);
        modelBatch.render(ground, environment);
        modelBatch.render(hero.instance, environment);
        for (PortEnemy enemy : enemies) {
            if (!enemy.dead) {
                modelBatch.render(enemy.instance, environment);
            }
        }
        modelBatch.end();

        hudBatch.begin();
        String hpLine = hero.fallen ? "TOBI CAIU \u2014 toque para renascer"
            : (breuDefeated ? "VITÓRIA! " : "") + "Vida de Tobi: " + hero.hp + "/" + hero.maxHp
            + " • Nível " + heroLevel + " • Fragmentos: " + soulFragments;
        hudFont.draw(hudBatch, hpLine, 24f, Gdx.graphics.getHeight() - 24f);
        hudFont.draw(hudBatch, hudMessage, 24f, Gdx.graphics.getHeight() - 48f);
        if (joystickActive) {
            hudFont.draw(hudBatch, "(", joystickOrigin.x + joystickDirection.x - 12f,
                Gdx.graphics.getHeight() - joystickOrigin.y + joystickDirection.y + 12f);
        }
        if (PortIcons.fragment != null) {
            hudBatch.draw(PortIcons.fragment, Gdx.graphics.getWidth() - 262f, 64f, 24f, 24f);
            hudFont.draw(hudBatch, "x" + soulFragments, Gdx.graphics.getWidth() - 232f, 70f);
        }
        if (PortIcons.potion != null) {
            hudBatch.draw(PortIcons.potion, Gdx.graphics.getWidth() - 262f, 28f, 24f, 24f);
        }
        if (demoninhoEnabled && PortIcons.skull != null) {
            hudBatch.draw(PortIcons.skull, Gdx.graphics.getWidth() - 56f, Gdx.graphics.getHeight() - 56f, 32f, 32f);
        }
        if (demoninhoUnlocked) {
            hudFont.setColor(demoninhoEnabled ? new Color(0.85f, 0.15f, 0.15f, 1f) : new Color(0.55f, 0.55f, 0.55f, 1f));
            hudFont.draw(hudBatch, PortDemoninho.HUD_TITLE + (demoninhoEnabled ? ": LIGADO" : ": desligado")
                + " (toque aqui para trocar)", 24f, Gdx.graphics.getHeight() - 70f);
            hudFont.setColor(new Color(0.85f, 0.72f, 0.49f, 1f));
        }
        if (demoninhoEnabled) {
            hudFont.setColor(new Color(0.85f, 0.15f, 0.15f, 1f));
            hudFont.draw(hudBatch, PortDemoninho.HUD_TITLE, Gdx.graphics.getWidth() - 220f, Gdx.graphics.getHeight() - 34f);
            hudFont.setColor(new Color(0.85f, 0.72f, 0.49f, 1f));
        }
        hudFont.draw(hudBatch, "POÇÃO x" + potionCount + " (" + POTION_COST + " fragmentos)",
            Gdx.graphics.getWidth() - 232f, 40f);
        hudFont.draw(hudBatch, "DARK WORLD \u2022 polegar esquerdo: andar \u2022 toque direito: golpear",
            24f, 24f);
        hudBatch.end();
    }

    @Override
    public void pause() {
        saveProgress();
    }

    @Override
    public void resize(int width, int height) {
        camera.viewportWidth = width;
        camera.viewportHeight = height;
        camera.update();
    }

    @Override
    public void dispose() {
        saveProgress();
        modelBatch.dispose();
        groundModel.dispose();
        heroModel.dispose();
        goblinModel.dispose();
        corruptedModel.dispose();
        guardianModel.dispose();
        if (demonGoblinModel != null) {
            demonGoblinModel.dispose();
        }
        if (demonCorruptedModel != null) {
            demonCorruptedModel.dispose();
        }
        if (demonGuardianModel != null) {
            demonGuardianModel.dispose();
        }
        PortIcons.dispose();
        PortAudio.dispose();
        hero.dispose();
        for (PortEnemy enemy : enemies) {
            enemy.dispose();
        }
        hudBatch.dispose();
        hudFont.dispose();
    }
}
