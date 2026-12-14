package design.reallife.darkworld;

import com.badlogic.gdx.Gdx;
import com.badlogic.gdx.graphics.Texture;

/**
 * Dark World — ícones de HUD recortados dos packs de ícones do usuário
 * (PIXARTS-STORE, fornecidos pelo dono do projeto). Carregamento seguro:
 * ícone ausente vira null e o HUD simplesmente não desenha.
 */
public final class PortIcons {
    public static Texture fragment;
    public static Texture potion;
    public static Texture skull;

    public static final String PATH_FRAGMENT = "icons/icon_fragment.png";
    public static final String PATH_POTION = "icons/icon_potion.png";
    public static final String PATH_SKULL = "icons/icon_skull.png";

    private PortIcons() {
    }

    public static void load() {
        fragment = safeLoad(PATH_FRAGMENT);
        potion = safeLoad(PATH_POTION);
        skull = safeLoad(PATH_SKULL);
    }

    private static Texture safeLoad(String path) {
        try {
            return new Texture(Gdx.files.internal(path));
        } catch (Exception e) {
            Gdx.app.error("PortIcons", "Ícone ausente, HUD segue sem ele: " + path);
            return null;
        }
    }

    public static void dispose() {
        if (fragment != null) {
            fragment.dispose();
            fragment = null;
        }
        if (potion != null) {
            potion.dispose();
            potion = null;
        }
        if (skull != null) {
            skull.dispose();
            skull = null;
        }
    }
}
