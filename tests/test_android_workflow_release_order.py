import pathlib
import re
import unittest


ROOT = pathlib.Path(__file__).resolve().parents[1]
WORKFLOW = ROOT / ".github" / "workflows" / "android-apk.yml"


def step_block(source: str, name: str) -> str:
    match = re.search(
        rf"(?ms)^      - name: {re.escape(name)}\n(.*?)(?=^      - name:|^      #|\Z)",
        source,
    )
    if not match:
        raise AssertionError(f"Etapa ausente no workflow: {name}")
    return match.group(0)


class AndroidWorkflowReleaseOrderTests(unittest.TestCase):
    def test_publication_only_occurs_after_emulator_validation(self):
        source = WORKFLOW.read_text(encoding="utf-8")
        names = [
            "Testar APK em emulador Android",
            "Preparar patch incremental Android",
            "Exportar PCK incremental para Android",
            "Publicar APK no GitHub Releases",
            "Publicar atualização incremental no GitHub Releases",
            "Salvar captura do jogo no emulador",
        ]
        positions = [source.index(f"      - name: {name}") for name in names]
        self.assertEqual(positions, sorted(positions))

    def test_release_and_patch_steps_require_previous_success(self):
        source = WORKFLOW.read_text(encoding="utf-8")
        guarded_steps = {
            "Preparar patch incremental Android": "success() && github.event_name",
            "Exportar PCK incremental para Android": "success() && steps.patch.outputs.has_patch",
            "Publicar APK no GitHub Releases": "if: ${{ success() }}",
            "Publicar atualização incremental no GitHub Releases": "success() && steps.patch.outputs.has_patch",
        }
        for name, guard in guarded_steps.items():
            with self.subTest(step=name):
                block = step_block(source, name)
                self.assertIn(guard, block)

    def test_emulator_screenshot_is_still_saved_even_after_failure(self):
        source = WORKFLOW.read_text(encoding="utf-8")
        block = step_block(source, "Salvar captura do jogo no emulador")
        self.assertIn("if: always()", block)


if __name__ == "__main__":
    unittest.main()
