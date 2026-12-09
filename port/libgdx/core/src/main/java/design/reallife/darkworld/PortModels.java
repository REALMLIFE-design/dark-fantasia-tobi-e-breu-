package design.reallife.darkworld;

import com.badlogic.gdx.Gdx;
import com.badlogic.gdx.graphics.Color;
import com.badlogic.gdx.graphics.VertexAttributes.Usage;
import com.badlogic.gdx.graphics.g3d.Material;
import com.badlogic.gdx.graphics.g3d.Model;
import com.badlogic.gdx.graphics.g3d.ModelInstance;
import com.badlogic.gdx.graphics.g3d.attributes.ColorAttribute;
import com.badlogic.gdx.graphics.g3d.utils.ModelBuilder;
import com.badlogic.gdx.math.collision.BoundingBox;
import net.mgsx.gltf.loaders.glb.GLBLoader;
import net.mgsx.gltf.scene3d.scene.SceneAsset;

/**
 * Utilitários de modelo do porte: carrega GLB do jogo original com
 * fallback para bloco provisório e normaliza escala por altura.
 */
public final class PortModels {
    private PortModels() {
    }

    public static Model loadOrBox(String path, ModelBuilder builder, Color color, float fallbackSize) {
        try {
            SceneAsset asset = new GLBLoader().load(Gdx.files.internal(path));
            return asset.scene.model;
        } catch (Exception e) {
            Gdx.app.error("PortModels", "Falha ao carregar " + path + "; usando bloco provisório", e);
            return builder.createBox(fallbackSize, fallbackSize, fallbackSize,
                new Material(ColorAttribute.createDiffuse(color)),
                Usage.Position | Usage.Normal);
        }
    }

    public static void normalizeToHeight(ModelInstance instance, float targetHeight) {
        BoundingBox bounds = instance.calculateBoundingBox(new BoundingBox());
        float height = bounds.getHeight();
        if (height <= 0.0001f) {
            return;
        }
        float scale = targetHeight / height;
        instance.transform.scale(scale, scale, scale);
    }
}
