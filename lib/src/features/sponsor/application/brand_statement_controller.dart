import 'dart:math';

import 'package:playchess2earn/src/core/utils/providers/file_saver.dart';
import 'package:playchess2earn/src/features/sponsor/application/sponsor_provider.dart';
import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'brand_statement_controller.g.dart';

/// The rows read so far, newest first, and whether the server has more.
class BrandStatementRows {
  const BrandStatementRows({
    required this.rows,
    required this.page,
    required this.hasMore,
    this.isLoadingMore = false,
  });

  final List<SponsorStatementRow> rows;

  /// The last page read, from 0.
  final int page;
  final bool hasMore;
  final bool isLoadingMore;

  BrandStatementRows copyWith({
    List<SponsorStatementRow>? rows,
    int? page,
    bool? hasMore,
    bool? isLoadingMore,
  }) => BrandStatementRows(
    rows: rows ?? this.rows,
    page: page ?? this.page,
    hasMore: hasMore ?? this.hasMore,
    isLoadingMore: isLoadingMore ?? this.isLoadingMore,
  );
}

/// A brand's money statement for one campaign filter.
///
/// One instance per `(slug, campaignId)`: choosing another campaign is a new
/// provider and so a fresh read from page 0, with nothing of the old filter
/// left behind to mix into it.
@riverpod
class BrandStatementController extends _$BrandStatementController {
  @override
  Future<BrandStatementRows> build(String slug, int? campaignId) async {
    final first = await ref.read(getBrandStatementUseCaseProvider)(
      slug,
      campaignId: campaignId,
    );

    return BrandStatementRows(
      rows: first.items,
      page: 0,
      hasMore: first.hasMore,
    );
  }

  /// Appends the next page.
  ///
  /// Paging is by offset and money keeps moving, so a row can be served again
  /// at the start of the next page; those are dropped. The filter may change
  /// while the page is in flight, which lets this controller go, so nothing is
  /// written after the await unless it is still alive. A failed page leaves
  /// what is on screen alone, and Load more is still there to try again.
  /// Fetches the next page, and says whether it arrived.
  ///
  /// False is a failure the caller has to show: a ledger that quietly puts the
  /// rows back looks like a button that does nothing, and on a page of money
  /// movements that is the one reading the viewer must not be left to guess at.
  Future<bool> loadMore() async {
    final current = state.value;

    if (current == null || !current.hasMore || current.isLoadingMore) {
      return true;
    }

    state = AsyncData(current.copyWith(isLoadingMore: true));

    try {
      final next = await ref.read(getBrandStatementUseCaseProvider)(
        slug,
        campaignId: campaignId,
        page: current.page + 1,
      );

      // The screen was left while the page loaded. Nothing to show it to, and
      // nothing failed.
      if (!ref.mounted) return true;

      state = AsyncData(
        BrandStatementRows(
          rows: _distinct(current.rows, next.items),
          page: current.page + 1,
          hasMore: next.hasMore,
        ),
      );

      return true;
    } on Object {
      if (ref.mounted) state = AsyncData(current);

      return false;
    }
  }

  /// Fetches the server's CSV as text and hands it to the platform as a file.
  Future<void> downloadCsv() async {
    // Taken before the await: the screen may be left while the file loads.
    final save = ref.read(fileSaverProvider);

    final text = await ref.read(getBrandStatementCsvUseCaseProvider)(
      slug,
      campaignId: campaignId,
    );

    await save(
      filename: statementFilename(slug, campaignId),
      text: text,
      mimeType: 'text/csv',
    );
  }

  static List<SponsorStatementRow> _distinct(
    List<SponsorStatementRow> held,
    List<SponsorStatementRow> incoming,
  ) {
    // The longest tail of what is held that the new page opens with again.
    // Never within a page: two payments can be identical down to the
    // millisecond, and both are real.
    final longest = min(held.length, incoming.length);
    final repeated = Iterable<int>.generate(longest, (i) => longest - i)
        .firstWhere(
          (k) =>
              _sameRows(held.sublist(held.length - k), incoming.sublist(0, k)),
          orElse: () => 0,
        );

    return [...held, ...incoming.skip(repeated)];
  }

  static bool _sameRows(
    List<SponsorStatementRow> a,
    List<SponsorStatementRow> b,
  ) =>
      a.indexed.every((entry) => _identity(entry.$2) == _identity(b[entry.$1]));

  static Object _identity(SponsorStatementRow row) => (
    row.at,
    row.kind,
    row.amount,
    row.campaignId,
    row.tournamentId,
    row.payer,
  );
}

/// `nordwing-statement.csv`, or `nordwing-statement-7.csv` for one campaign —
/// the name the server's own download would carry.
String statementFilename(String slug, int? campaignId) =>
    '$slug-statement${campaignId == null ? '' : '-$campaignId'}.csv';
