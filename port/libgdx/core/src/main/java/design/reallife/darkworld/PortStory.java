package design.reallife.darkworld;

/**
 * Campanha do porte — capítulos copiados verbatim de scripts/story_cutscenes.gd
 * do jogo original Dark World: A Lenda de Tobi e Breu (Godot 4.3).
 *
 * Os capítulos aparecem no HUD conforme a progressão das ondas:
 *   PRÓLOGO completo no início da aventura, CAPÍTULO I com a primeira onda de elite.
 */
public final class PortStory {

    public static final String[][] CHAPTERS = {
        {
            "PRÓLOGO  •  UMA HISTÓRIA ANTIGA",
            "Era uma vez…",
            "Era uma vez um mundo costurado por rios brilhantes, florestas antigas e pequenas luzes que dançavam no céu. No coração desse lugar pulsava o Coração Rubro, uma joia mágica que mantinha o equilíbrio entre todas as coisas. Dizem que, enquanto sua luz brilhasse, até a noite teria sonhos tranquilos.",
            "Mas toda história guarda um dia que muda tudo…"
        },
        {
            "PRÓLOGO  •  A NOITE SEM ESTRELAS",
            "Quando a luz se calou",
            "Numa noite em que nenhuma estrela apareceu, uma sombra levou o Coração Rubro do templo. Uma névoa cinzenta despertou e começou a cobrir caminhos, rios e lembranças. Alguns moradores esqueceram canções antigas; outros já não reconheciam o próprio lar. E o mundo, pouco a pouco, deixou de contar suas histórias.",
            "Foi então que dois pequenos destinos se encontraram."
        },
        {
            "PRÓLOGO  •  DOIS AMIGOS",
            "Tobi e Breu",
            "Muito antes daquela noite, Tobi encontrou Breu ainda pequeno, perdido perto da floresta. Ninguém sabia de onde ele tinha vindo, mas Tobi percebeu que aquele companheiro precisava de um amigo. Desde então, os dois dividiram trilhas, sustos, risadas e promessas. Agora, Breu sente a névoa antes de todos — e Tobi não vai deixá-lo enfrentar esse medo sozinho.",
            "Porque até a maior aventura começa com uma amizade."
        },
        {
            "CAPÍTULO I  •  O CHAMADO",
            "O conselho de Azulan",
            "Ao ver a névoa se aproximar de sua casa, Tobi procurou o velho Mestre Azulan. O sábio observou uma marca rubra deixada pela sombra e ficou em silêncio por um longo instante. Então revelou que a pista apontava para terras esquecidas, onde um Guardião vigiava um segredo antigo. Tobi apertou a mão do amigo. A jornada pelo Coração Rubro estava prestes a começar.",
            "Abra o caminho, ajude quem encontrar e descubra o primeiro segredo."
        }
    };

    /** Onda em que cada capítulo (índice em CHAPTERS) é exibido; PRÓLOGO (0) fica no início. */
    public static final int[] WAVE_FOR_CHAPTER = {0, 1, 3, 5};

    private PortStory() {
    }

    /** Índice do capítulo que estreia nesta onda, ou -1 se nenhum. */
    public static int chapterForWave(int waveCount) {
        for (int i = 0; i < WAVE_FOR_CHAPTER.length; i++) {
            if (WAVE_FOR_CHAPTER[i] == waveCount && waveCount > 0) {
                return i;
            }
        }
        return -1;
    }

    /** Linha curta para o HUD: capítulo + título. */
    public static String hudLineFor(int chapterIndex) {
        if (chapterIndex < 0 || chapterIndex >= CHAPTERS.length) {
            return null;
        }
        return CHAPTERS[chapterIndex][0] + " \u2014 " + CHAPTERS[chapterIndex][1];
    }
}
