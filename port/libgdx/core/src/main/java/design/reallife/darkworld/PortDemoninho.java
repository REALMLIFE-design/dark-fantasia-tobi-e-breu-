package design.reallife.darkworld;

import com.badlogic.gdx.Gdx;
import com.badlogic.gdx.graphics.Texture;

/**
 * Dark World — Modo Demoninho (atualização grande de fim de semana).
 * Config dos demônios de Breu: desbloqueado ao derrotar Breu, inimigos
 * ficam mais rápidos, fortes e usam modelos de demônio CC0.
 */
public final class PortDemoninho {
    /** Multiplicador de velocidade de perseguição dos demônios. */
    public static final float SPEED_MULTIPLIER = 1.15f;
    /** Dano extra fixo dos demônios. */
    public static final int DAMAGE_BONUS = 2;
    /** Vida extra fixa dos demônios. */
    public static final float HP_BONUS = 25f;
    /** Título vermelho no HUD quando o modo está ativo. */
    public static final String HUD_TITLE = "MODO DEMONINHO";
    /** Frase de aviso ao entrar no modo. */
    public static final String HUD_TAGLINE = "Os demônios de Breu caçam você!";

    /** Modelos GLB CC0 (codepawl/pixel-atlas-glb, domínio público). */
    public static final String MODEL_GOBLIN = "models/demoninho/demon.glb";
    public static final String MODEL_CORROMPIDO = "models/demoninho/fire_demon.glb";
    public static final String MODEL_GUARDIAO = "models/demoninho/ice_demon.glb";

    private PortDemoninho() {
    }
}
