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
 * Herói da fatia de combate do porte libGDX: vida, dano recebido
 * e renascimento após cair, preservando o loop básico de RPG.
 */
public class PortHero {
    public static final int MAX_HP = 100;

    public final Model model;
    public final ModelInstance instance;
    public final Vector3 position = new Vector3(0f, 1.25f, 0f);
    public int hp = MAX_HP;
    public int maxHp = MAX_HP;
    public boolean fallen = false;
    private final Color baseColor = new Color(0.55f, 0.42f, 0.31f, 1f);
    private float hurtFlashTimer = 0f;
    private final boolean ownsModel;
    private final float baseY;

    public PortHero(ModelBuilder builder) {
        model = builder.createBox(1.1f, 2.5f, 1.1f,
            new Material(ColorAttribute.createDiffuse(baseColor)),
            Usage.Position | Usage.Normal);
        instance = new ModelInstance(model);
        ownsModel = true;
        baseY = 1.25f;
        instance.transform.setTranslation(position);
    }

    public PortHero(Model external) {
        model = external;
        instance = new ModelInstance(external);
        PortModels.normalizeToHeight(instance, 2.5f);
        ownsModel = false;
        baseY = 0f;
        position.set(0f, baseY, 0f);
        instance.transform.setTranslation(position);
    }

    public void update(float delta) {
        if (hurtFlashTimer > 0f) {
            hurtFlashTimer = Math.max(0f, hurtFlashTimer - delta);
            Color current = hurtFlashTimer > 0f ? Color.SCARLET : baseColor;
            try {
                instance.materials.first().set(ColorAttribute.createDiffuse(current));
            } catch (Exception ignored) {
            }
        }
    }

    public void takeDamage(int amount) {
        if (fallen) {
            return;
        }
        hp = Math.max(0, hp - amount);
        hurtFlashTimer = 0.18f;
        PortAudio.play(PortAudio.heroHurt);
        if (hp == 0) {
            fallen = true;
        }
    }

    public void respawn() {
        hp = maxHp;
        fallen = false;
        position.set(0f, baseY, 0f);
        instance.transform.setTranslation(position);
    }

    public void dispose() {
        if (ownsModel) {
            model.dispose();
        }
    }
}
