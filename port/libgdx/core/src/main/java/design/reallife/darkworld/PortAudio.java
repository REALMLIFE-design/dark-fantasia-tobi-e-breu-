package design.reallife.darkworld;

import com.badlogic.gdx.Gdx;
import com.badlogic.gdx.audio.Sound;

/**
 * Sons do porte (aditivo). Todos os arquivos são CC0 1.0 do pack
 * "RPG Audio" da Kenney (kenney.nl) — ver LICENSE-CC0-kenney-rpg-audio.txt
 * em android/assets/sounds/. Carregamento tolerante: se um arquivo faltar
 * ou falhar, o jogo continua mudo naquele evento (nunca crasha).
 */
public final class PortAudio {
    public static Sound swordHit;      // espada acerta inimigo (knife_slice)
    public static Sound enemyDown;     // inimigo derrotado (chop)
    public static Sound heroHurt;      // herói toma dano (drop_leather)
    public static Sound potionDrink;   // beber poção (metal_pot)
    public static Sound potionBuy;     // comprar poção (handle_coins)
    public static Sound waveCleared;   // onda limpa / recompensa (handle_coins_2)
    public static Sound uiClick;       // toggle do Modo Demoninho (metal_click)
    public static Sound breuAwaken;    // Breu desperta (creak)
    public static Sound victory;       // vitória final (book_close)

    private PortAudio() {
    }

    public static void load() {
        swordHit = safeLoad("sounds/knife_slice.ogg");
        enemyDown = safeLoad("sounds/chop.ogg");
        heroHurt = safeLoad("sounds/drop_leather.ogg");
        potionDrink = safeLoad("sounds/metal_pot_1.ogg");
        potionBuy = safeLoad("sounds/handle_coins.ogg");
        waveCleared = safeLoad("sounds/handle_coins_2.ogg");
        uiClick = safeLoad("sounds/metal_click.ogg");
        breuAwaken = safeLoad("sounds/creak_2.ogg");
        victory = safeLoad("sounds/book_close.ogg");
    }

    /** Toca o som se ele existir; qualquer falha é engolida (jogo > áudio). */
    public static void play(Sound sound) {
        if (sound == null) {
            return;
        }
        try {
            sound.play();
        } catch (Exception e) {
            Gdx.app.error("PortAudio", "falha ao tocar som", e);
        }
    }

    public static void dispose() {
        if (swordHit != null) swordHit.dispose();
        if (enemyDown != null) enemyDown.dispose();
        if (heroHurt != null) heroHurt.dispose();
        if (potionDrink != null) potionDrink.dispose();
        if (potionBuy != null) potionBuy.dispose();
        if (waveCleared != null) waveCleared.dispose();
        if (uiClick != null) uiClick.dispose();
        if (breuAwaken != null) breuAwaken.dispose();
        if (victory != null) victory.dispose();
        swordHit = null;
        enemyDown = null;
        heroHurt = null;
        potionDrink = null;
        potionBuy = null;
        waveCleared = null;
        uiClick = null;
        breuAwaken = null;
        victory = null;
    }

    private static Sound safeLoad(String path) {
        try {
            return Gdx.audio.newSound(Gdx.files.internal(path));
        } catch (Exception e) {
            Gdx.app.error("PortAudio", "som ausente ou inválido: " + path, e);
            return null;
        }
    }
}
