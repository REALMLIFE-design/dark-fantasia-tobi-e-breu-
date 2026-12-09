package design.reallife.darkworld;

import com.badlogic.gdx.ApplicationAdapter;
import com.badlogic.gdx.Gdx;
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
import com.badlogic.gdx.input.GestureDetector.GestureListener;
import com.badlogic.gdx.math.Intersector;
import com.badlogic.gdx.math.Plane;
import com.badlogic.gdx.math.Vector2;
import com.badlogic.gdx.math.Vector3;
import com.badlogic.gdx.math.collision.Ray;
import com.badlogic.gdx.utils.Array;

/**
 * Dark World — vertical slice em libGDX (fase 2 do plano de porte).
 * Chão painterly procedural, herói controlado por toque e câmera de perseguição.
 * Modelos GLB do jogo original entram em fases posteriores (conversão g3db).
 */
public class DarkWorldGame extends ApplicationAdapter {
    private static final float GROUND_HALF = 60f;
    private static final float HERO_SPEED = 9f;

    private PerspectiveCamera camera;
    private ModelBatch modelBatch;
    private Environment environment;
    private Model groundModel;
    private Model heroModel;
    private Model enemyModel;
    private ModelInstance ground;
    private ModelInstance hero;
    private final Array<ModelInstance> enemies = new Array<>();
    private final Vector3 heroPosition = new Vector3(0f, 1.25f, 0f);
    private final Vector3 moveTarget = new Vector3(heroPosition);
    private final Vector3 touchPoint = new Vector3();
    private final Plane groundPlane = new Plane(new Vector3(0f, 1f, 0f), 0f);
    private SpriteBatch hudBatch;
    private BitmapFont hudFont;
    private String hudMessage = "DARK WORLD \u2014 PORTE libGDX \u2022 toque para andar";

    @Override
    public void create() {
        modelBatch = new ModelBatch();
        environment = new Environment();
        environment.set(new ColorAttribute(ColorAttribute.AmbientLight, 0.45f, 0.44f, 0.5f, 1f));
        environment.add(new DirectionalLight().set(0.85f, 0.78f, 0.65f, -0.4f, -0.8f, -0.3f));

        camera = new PerspectiveCamera(62f, Gdx.graphics.getWidth(), Gdx.graphics.getHeight());
        camera.near = 0.5f;
        camera.far = 300f;
        camera.position.set(heroPosition.x, 12f, heroPosition.z + 14f);
        camera.lookAt(heroPosition);
        camera.update();

        ModelBuilder builder = new ModelBuilder();
        groundModel = builder.createBox(GROUND_HALF * 2f, 0.5f, GROUND_HALF * 2f,
            new Material(ColorAttribute.createDiffuse(new Color(0.23f, 0.33f, 0.19f, 1f))),
            Usage.Position | Usage.Normal);
        ground = new ModelInstance(groundModel);
        ground.transform.setTranslation(0f, -0.25f, 0f);

        heroModel = builder.createBox(1.1f, 2.5f, 1.1f,
            new Material(ColorAttribute.createDiffuse(new Color(0.55f, 0.42f, 0.31f, 1f))),
            Usage.Position | Usage.Normal);
        hero = new ModelInstance(heroModel);
        hero.transform.setTranslation(heroPosition);

        enemyModel = builder.createBox(1.2f, 2f, 1.2f,
            new Material(ColorAttribute.createDiffuse(new Color(0.3f, 0.18f, 0.34f, 1f))),
            Usage.Position | Usage.Normal);
        float[][] enemySpots = {{10f, 6f}, {-14f, 8f}, {6f, -16f}, {-9f, -11f}, {18f, -4f}, {-20f, -3f}};
        for (float[] spot : enemySpots) {
            ModelInstance enemy = new ModelInstance(enemyModel);
            enemy.transform.setTranslation(spot[0], 1f, spot[1]);
            enemies.add(enemy);
        }

        hudBatch = new SpriteBatch();
        hudFont = new BitmapFont();
        hudFont.setColor(new Color(0.85f, 0.72f, 0.49f, 1f));

        Gdx.input.setInputProcessor(new GestureDetector(new GestureListener() {
            @Override
            public boolean touchDown(float x, float y, int pointer, int button) {
                setMoveTargetFromScreen(x, y);
                return true;
            }

            @Override
            public boolean pan(float x, float y, float deltaX, float deltaY) {
                setMoveTargetFromScreen(x, y);
                return true;
            }

            @Override
            public boolean tap(float x, float y, int count, int button) {
                return false;
            }

            @Override
            public boolean longPress(float x, float y) {
                return false;
            }

            @Override
            public boolean fling(float velocityX, float velocityY, int button) {
                return false;
            }

            @Override
            public boolean zoom(float initialDistance, float distance) {
                return false;
            }

            @Override
            public boolean pinch(Vector2 initialPointer1, Vector2 initialPointer2, Vector2 pointer1, Vector2 pointer2) {
                return false;
            }

            @Override
            public void panStop(float x, float y, int pointer, int button) {
            }
        }));
    }

    private void setMoveTargetFromScreen(float screenX, float screenY) {
        Ray pickRay = camera.getPickRay(screenX, screenY);
        if (Intersector.intersectRayPlane(pickRay, groundPlane, touchPoint)) {
            float clampedX = Math.max(-GROUND_HALF, Math.min(GROUND_HALF, touchPoint.x));
            float clampedZ = Math.max(-GROUND_HALF, Math.min(GROUND_HALF, touchPoint.z));
            moveTarget.set(clampedX, 1.25f, clampedZ);
        }
    }

    @Override
    public void render() {
        float delta = Gdx.graphics.getDeltaTime();
        Vector3 walkDelta = new Vector3(moveTarget).sub(heroPosition);
        walkDelta.y = 0f;
        if (walkDelta.len() > 0.2f) {
            walkDelta.nor().scl(Math.min(HERO_SPEED * delta, walkDelta.len()));
            heroPosition.add(walkDelta);
            hero.transform.setTranslation(heroPosition);
        }
        camera.position.set(heroPosition.x, 12f, heroPosition.z + 14f);
        camera.lookAt(heroPosition);
        camera.update();

        Gdx.gl.glViewport(0, 0, Gdx.graphics.getWidth(), Gdx.graphics.getHeight());
        Gdx.gl.glClearColor(0.09f, 0.08f, 0.12f, 1f);
        Gdx.gl.glClear(GL20.GL_COLOR_BUFFER_BIT | GL20.GL_DEPTH_BUFFER_BIT);

        modelBatch.begin(camera);
        modelBatch.render(ground, environment);
        modelBatch.render(hero, environment);
        modelBatch.render(enemies, environment);
        modelBatch.end();

        hudBatch.begin();
        hudFont.draw(hudBatch, hudMessage, 24f, Gdx.graphics.getHeight() - 24f);
        hudBatch.end();
    }

    @Override
    public void resize(int width, int height) {
        camera.viewportWidth = width;
        camera.viewportHeight = height;
        camera.update();
    }

    @Override
    public void dispose() {
        modelBatch.dispose();
        groundModel.dispose();
        heroModel.dispose();
        enemyModel.dispose();
        hudBatch.dispose();
        hudFont.dispose();
    }
}
