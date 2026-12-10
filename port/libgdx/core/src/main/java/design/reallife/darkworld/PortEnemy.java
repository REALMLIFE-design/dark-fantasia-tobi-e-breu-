package design.reallife.darkworld;

import com.badlogic.gdx.graphics.Color;
import com.badlogic.gdx.graphics.VertexAttributes.Usage;
import com.badlogic.gdx.graphics.g3d.Material;
import com.badlogic.gdx.graphics.g3d.Model;
import com.badlogic.gdx.graphics.g3d.ModelInstance;
import com.badlogic.gdx.graphics.g3d.attributes.ColorAttribute;
import com.badlogic.gdx.graphics.g3d.utils.ModelBuilder;
import com.badlogic.gdx.math.Vector3;

/**
 * Inimigo da fatia de combate do porte libGDX: persegue o herói,
 * ataca por contato com recarga e pisca em vermelho ao ser atingido.
 */
public class PortEnemy {
    private static final float AGGRO_RADIUS = 18f;
    private static final float ATTACK_RANGE = 1.9f;
    private static final float ATTACK_COOLDOWN = 1.2f;
    private static final float CHASE_SPEED = 3.2f;
    private static final float FLASH_DURATION = 0.18f;

    public final Model model;
    public final ModelInstance instance;
    public final Vector3 position = new Vector3();
    public final String name;
    public final float baseMaxHp;
    public final int baseDamage;
    public final float chaseSpeed;
    public float hp = 60f;
    public float maxHp = 60f;
    public int damage = 8;
    public boolean dead = false;
    public boolean elite = false;
    private float attackTimer = 0f;
    private float flashTimer = 0f;
    private final Color baseColor;
    private final float baseY;
    private final boolean ownsModel;

    public PortEnemy(ModelBuilder builder, float x, float z, Color color) {
        this(builder, x, z, color, "Corrompido", 1.2f, CHASE_SPEED, 60f, 8);
    }

    public PortEnemy(ModelBuilder builder, float x, float z, Color color, String name, float size,
                     float chaseSpeed, float baseHp, int baseDamage) {
        this.name = name;
        this.chaseSpeed = chaseSpeed;
        this.baseMaxHp = baseHp;
        this.baseDamage = baseDamage;
        hp = baseHp;
        maxHp = baseHp;
        damage = baseDamage;
        baseColor = new Color(color);
        model = builder.createBox(size, size * 1.67f, size,
            new Material(ColorAttribute.createDiffuse(color)),
            Usage.Position | Usage.Normal);
        instance = new ModelInstance(model);
        baseY = size * 0.83f;
        ownsModel = true;
        position.set(x, baseY, z);
        instance.transform.setTranslation(position);
    }

    public PortEnemy(Model external, float x, float z, String enemyName, float targetHeight,
                     float enemyChaseSpeed, float baseHp, int typeBaseDamage) {
        name = enemyName;
        chaseSpeed = enemyChaseSpeed;
        baseMaxHp = baseHp;
        baseDamage = typeBaseDamage;
        hp = baseHp;
        maxHp = baseHp;
        damage = typeBaseDamage;
        baseColor = new Color(Color.WHITE);
        baseY = 0f;
        ownsModel = false;
        model = external;
        instance = new ModelInstance(external);
        PortModels.normalizeToHeight(instance, targetHeight);
        position.set(x, baseY, z);
        instance.transform.setTranslation(position);
    }

    public void revive(float x, float z) {
        dead = false;
        hp = maxHp;
        position.set(x, baseY, z);
        instance.transform.setTranslation(position);
    }

    /**
     * Transforma este inimigo no visual de Breu, o senhor das trevas:
     * troca a malha pelo modelo sombrio compartilhado (a posse continua do jogo).
     */
    public void becomeBreu(Model breuMesh, float targetHeight) {
        model = breuMesh;
        instance = new ModelInstance(breuMesh);
        PortModels.normalizeToHeight(instance, targetHeight);
        instance.transform.setTranslation(position);
        ownsModel = false;
    }

    public void update(float delta, Vector3 heroPosition, PortHero hero) {
        if (dead) {
            return;
        }
        if (attackTimer > 0f) {
            attackTimer = Math.max(0f, attackTimer - delta);
        }
        if (flashTimer > 0f) {
            flashTimer = Math.max(0f, flashTimer - delta);
            applyColor(flashTimer > 0f ? (elite ? Color.GOLD : Color.RED) : baseColor);
        }
        Vector3 toHero = new Vector3(heroPosition).sub(position);
        toHero.y = 0f;
        float distance = toHero.len();
        if (distance < AGGRO_RADIUS && distance > 0.01f) {
            toHero.nor();
            if (distance > ATTACK_RANGE * 0.85f) {
                position.add(toHero.scl(chaseSpeed * delta));
                instance.transform.setTranslation(position);
            }
            if (distance <= ATTACK_RANGE && attackTimer == 0f) {
                hero.takeDamage(damage);
                attackTimer = ATTACK_COOLDOWN;
            }
        }
    }

    public void takeDamage(int amount) {
        if (dead) {
            return;
        }
        hp = Math.max(0f, hp - amount);
        flashTimer = FLASH_DURATION;
        if (hp == 0f) {
            dead = true;
        }
    }

    public void dispose() {
        if (ownsModel) {
            model.dispose();
        }
    }

    private void applyColor(Color color) {
        instance.materials.first().set(ColorAttribute.createDiffuse(color));
    }
}
