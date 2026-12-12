import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:vault_task_app/core/di/service_locator.dart';
import 'package:vault_task_app/features/tasks/presentation/pages/task_detail_page.dart';
import 'package:vault_task_app/features/vault/domain/entities/search_result_entity.dart';
import 'package:vault_task_app/features/vault/presentation/bloc/search_cubit.dart';
import 'package:vault_task_app/features/vault/presentation/bloc/vault_bloc.dart';
import 'package:vault_task_app/features/vault/presentation/pages/note_editor_page.dart';

class VaultSearchPage extends StatelessWidget {
  const VaultSearchPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<SearchCubit>(),
      child: const _VaultSearchBody(),
    );
  }
}

class _VaultSearchBody extends StatefulWidget {
  const _VaultSearchBody();

  @override
  State<_VaultSearchBody> createState() => _VaultSearchBodyState();
}

class _VaultSearchBodyState extends State<_VaultSearchBody> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _openResult(BuildContext context, SearchResultEntity item) {
    if (item.type == SearchEntityType.task) {
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => TaskDetailPage(taskId: item.entityId),
        ),
      );
      return;
    }

    final note = context.read<VaultBloc>().state.noteById(item.entityId);
    if (note != null) {
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => NoteEditorPage(initialNote: note),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: TextField(
          controller: _controller,
          autofocus: true,
          onChanged: (q) => context.read<SearchCubit>().onQueryChanged(q),
          decoration: InputDecoration(
            hintText: 'ابحث فورياً في المهام والمقالات (FTS5)...',
            border: InputBorder.none,
            enabledBorder: InputBorder.none,
            focusedBorder: InputBorder.none,
            filled: false,
            suffixIcon: _controller.text.isEmpty
                ? null
                : IconButton(
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () {
                      _controller.clear();
                      context.read<SearchCubit>().clear();
                      setState(() {});
                    },
                  ),
          ),
        ),
      ),
      body: BlocBuilder<SearchCubit, SearchState>(
        builder: (context, state) {
          if (state.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          if (state.errorMessage != null) {
            return Center(child: Text(state.errorMessage!));
          }

          if (state.query.trim().isEmpty) {
            return const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.manage_search_rounded,
                    size: 52,
                    color: Color(0xFF64748B),
                  ),
                  SizedBox(height: 12),
                  Text(
                    'بحث محلي فائق السرعة بدون إنترنت',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'اكتب أي كلمة من عنوان أو محتوى مهمة أو مقالة',
                    style: TextStyle(fontSize: 13, color: Color(0xFF94A3B8)),
                  ),
                ],
              ),
            );
          }

          if (state.results.isEmpty) {
            return const Center(
              child: Text(
                'لا توجد نتائج مطابقة',
                style: TextStyle(color: Color(0xFF94A3B8)),
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: state.results.length,
            itemBuilder: (context, index) {
              final item = state.results[index];
              final isTask = item.type == SearchEntityType.task;
              final badgeColor = isTask
                  ? Theme.of(context).colorScheme.primary
                  : Theme.of(context).colorScheme.secondary;

              return Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: ListTile(
                  leading: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: badgeColor.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      isTask ? Icons.task_alt_rounded : Icons.article_rounded,
                      color: badgeColor,
                    ),
                  ),
                  title: Text(
                    item.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: item.bodyPreview.isEmpty
                      ? Text(
                          isTask ? 'مهمة' : 'مقالة',
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFF94A3B8),
                          ),
                        )
                      : Text(
                          item.bodyPreview,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFF94A3B8),
                          ),
                        ),
                  onTap: () => _openResult(context, item),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
