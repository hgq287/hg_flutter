#!/usr/bin/env node
// Scaffolds a clean feature slice under lib/features/<name>.
// Usage: node scripts/new-feature.mjs orders

import fs from 'node:fs';
import path from 'node:path';
import {fileURLToPath} from 'node:url';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const root = path.resolve(__dirname, '..');
const rawName = (process.argv[2] || '').trim().toLowerCase();

if (!rawName || !/^[a-z][a-z0-9_]*$/.test(rawName)) {
  console.error('Usage: node scripts/new-feature.mjs <snake_case_feature_name>');
  process.exit(1);
}

const pascal = rawName
  .split('_')
  .map(part => part.charAt(0).toUpperCase() + part.slice(1))
  .join('');

const featureDir = path.join(root, 'lib', 'features', rawName);
if (fs.existsSync(featureDir)) {
  console.error('Feature already exists:', featureDir);
  process.exit(1);
}

fs.mkdirSync(path.join(featureDir, 'data'), {recursive: true});
fs.mkdirSync(path.join(featureDir, 'model'), {recursive: true});
fs.mkdirSync(path.join(featureDir, 'presentation'), {recursive: true});

fs.writeFileSync(
  path.join(featureDir, 'model', `${rawName}_model.dart`),
  `final class ${pascal}Model {
  const ${pascal}Model({required this.id, required this.title});

  final String id;
  final String title;
}
`,
);

fs.writeFileSync(
  path.join(featureDir, 'data', `${rawName}_api.dart`),
  `import 'package:hg_flutter/core/http/api_client.dart';
import 'package:hg_flutter/features/${rawName}/model/${rawName}_model.dart';

final class ${pascal}Api {
  const ${pascal}Api(this._client);

  final ApiClient _client;

  Future<List<${pascal}Model>> list() async {
    final data = await _client.get('/v1/${rawName}');
    final items = (data['items'] as List<dynamic>? ?? const []);
    return items
        .whereType<Map<String, dynamic>>()
        .map(
          (row) => ${pascal}Model(
            id: row['id']?.toString() ?? '',
            title: row['title']?.toString() ?? '',
          ),
        )
        .toList();
  }
}
`,
);

fs.writeFileSync(
  path.join(featureDir, 'presentation', `${rawName}_screen.dart`),
  `import 'package:material_ui/material_ui.dart';
import 'package:hg_flutter/shared/ui/app_header_bar.dart';
import 'package:hg_flutter/shared/ui/app_text.dart';

class ${pascal}Screen extends StatelessWidget {
  const ${pascal}Screen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            AppHeaderBar(title: '${pascal}'),
            Expanded(
              child: Center(
                child: AppText('${pascal} feature ready', variant: AppTextVariant.body),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
`,
);

console.log(`Created feature slice at lib/features/${rawName}`);
