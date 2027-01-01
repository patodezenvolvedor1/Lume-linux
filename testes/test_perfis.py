import importlib.machinery
import importlib.util
import tempfile
import unittest
from pathlib import Path

RAIZ = Path(__file__).resolve().parent.parent
carregador = importlib.machinery.SourceFileLoader(
    "lume", str(RAIZ / "rootfs/usr/bin/lume-personalizar"))
lume = importlib.util.module_from_spec(importlib.util.spec_from_loader("lume", carregador))
carregador.exec_module(lume)

PERFIS = [*(RAIZ / "rootfs/usr/share/lume/perfis").glob("*.perfil"),
          *(RAIZ / "laboratorio").glob("*.perfil")]


class Perfis(unittest.TestCase):
    def escrever(self, texto):
        f = tempfile.NamedTemporaryFile("w", suffix=".perfil", delete=False)
        f.write(texto)
        f.close()
        self.addCleanup(Path(f.name).unlink)
        return f.name

    def test_todos_os_perfis_sao_validos(self):
        self.assertGreaterEqual(len(PERFIS), 7)
        for p in PERFIS:
            with self.subTest(perfil=p.name):
                self.assertEqual(lume.ler(p)[1], [])

    def test_papel_de_parede_dos_perfis_existe(self):
        for p in PERFIS:
            imagem = lume.ler(p)[0]["fundo"]["imagem"]
            if imagem:
                with self.subTest(perfil=p.name):
                    self.assertTrue((RAIZ / "wallpapers" / imagem).is_file())

    def test_valores_errados_sao_recusados(self):
        ruim = self.escrever("[painel]\nlayout = redondo\naltura = 500\n"
                             "[fundo]\ncor = azul\nimagem = ../x.png\n")
        self.assertEqual(len(lume.ler(ruim)[1]), 4)

    def test_erro_de_digitacao_e_avisado(self):
        self.assertIn("opcao desconhecida", lume.ler(self.escrever("[painel]\nalura = 30\n"))[1][0])

    def test_arquivo_quebrado_nao_derruba(self):
        self.assertTrue(lume.ler(self.escrever("isto nao e um perfil"))[1])

    def test_salvar_e_ler_de_volta(self):
        destino = self.escrever("")
        dados = lume.ler(PERFIS[0])[0]
        lume.gravar(dados, destino)
        self.assertEqual(lume.ler(destino), (dados, []))


if __name__ == "__main__":
    unittest.main()
