import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lokma/core/errors.dart';
import 'package:lokma/l10n/app_localizations.dart';

Widget adminAsync<T>(
  AsyncValue<T> v,
  AppLocalizations l,
  Widget Function(T) data,
) => v.when(
  loading: () => const Center(child: CircularProgressIndicator()),
  error: (e, _) => Center(child: Text(friendlyError(e, l))),
  data: data,
);
