import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:file_picker/file_picker.dart';

void main() async {
  // Garante que o Flutter esteja pronto antes de rodar código assíncrono
  WidgetsFlutterBinding.ensureInitialized();

  // Inicializa a conexão com o projeto Supabase
  await Supabase.initialize(
    url:
        'https://sigarlekfknblxsndbic.supabase.co', // URL do seu projeto Supabase
    anonKey:
        'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InNpZ2FybGVrZmtuYmx4c25kYmljIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NjIxODc0NTQsImV4cCI6MjA3Nzc2MzQ1NH0._KcSNOgTfFiv9k731NYOTCjxmhRZLCYCYq2I9fWsAIA', // Chave pública (anon key) do seu projeto
  );

  runApp(
    const MaterialApp(home: UploadPage(), debugShowCheckedModeBanner: false),
  );
}

class UploadPage extends StatefulWidget {
  const UploadPage({super.key});

  @override
  State<UploadPage> createState() => _UploadPageState();
}

class _UploadPageState extends State<UploadPage> {
  // Variável para mostrar indicador de carregamento (true = carregando)
  bool loading = false;

  // Lista que armazenará os arquivos retornados do bucket "uploads"
  List<FileObject> arquivos = [];

  // Função responsável por escolher e enviar o arquivo ao Supabase
  Future<void> uploadFile() async {
    // Abre o seletor de arquivos (permite escolher um arquivo local)
    final result = await FilePicker.platform.pickFiles(withData: true);

    // Se o usuário cancelar, sai da função
    if (result == null) return;

    // Mostra o indicador de carregamento
    setState(() => loading = true);

    try {
      // Pega o arquivo selecionado
      final file = result.files.single;

      // Acessa o cliente Supabase (já inicializado no main)
      final supabase = Supabase.instance.client;

      // Envia o arquivo para o bucket chamado "uploads"
      // uploadBinary = envia bytes diretamente
      await supabase.storage
          .from('uploads')
          .uploadBinary(file.name, file.bytes!);

      // Mostra uma mensagem confirmando o envio com o nome do arquivo
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('✅ Enviado: ${file.name}')));

      // Após enviar, atualiza a lista de arquivos exibidos
      await listarArquivos();
    } catch (e) {
      // Se der erro, mostra uma mensagem com o erro
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('❌ Erro: $e')));
    }

    // Oculta o indicador de carregamento
    setState(() => loading = false);
  }

  // Função para buscar e listar todos os arquivos no bucket "uploads"
  Future<void> listarArquivos() async {
    // Acessa o cliente Supabase
    final supabase = Supabase.instance.client;

    // Busca os arquivos dentro do bucket "uploads"
    final response = await supabase.storage.from('uploads').list();

    // Atualiza o estado (a tela) com a nova lista de arquivos
    setState(() {
      arquivos = response;
    });
  }

  // Função que roda automaticamente quando a tela é aberta
  @override
  void initState() {
    super.initState();
    // Ao abrir a tela, chama a função que lista os arquivos
    listarArquivos();
  }

  // Função responsável por montar a interface da tela
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Upload e Lista - Supabase')),

      body: loading
          // Se "loading" for true, mostra o círculo de carregamento
          ? const Center(child: CircularProgressIndicator())
          // Caso contrário, mostra o conteúdo principal
          : RefreshIndicator(
              onRefresh: listarArquivos,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  ElevatedButton(
                    onPressed: uploadFile,
                    child: const Text('Selecionar e Enviar Arquivo'),
                  ),

                  const SizedBox(height: 20), // Espaço entre elementos
                  // Título da seção de arquivos
                  const Text(
                    '📂 Arquivos no Supabase:',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),

                  const SizedBox(height: 10),
                  if (arquivos.isEmpty)
                    const Text('Nenhum arquivo encontrado.'),
                  for (final file in arquivos)
                    ListTile(
                      leading: const Icon(Icons.insert_drive_file),
                      title: Text(file.name), // Nome do arquivo
                      // Ao clicar no item, mostra o link público do arquivo
                      onTap: () {
                        // Gera o link público do arquivo (pode ser aberto no navegador)
                        final url = Supabase.instance.client.storage
                            .from('uploads')
                            .getPublicUrl(file.name);

                        // Mostra a URL em uma mensagem temporária na tela
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('URL copiada:\n$url')),
                        );
                      },
                    ),
                ],
              ),
            ),
    );
  }
}
