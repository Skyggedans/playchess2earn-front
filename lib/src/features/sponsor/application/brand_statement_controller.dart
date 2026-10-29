import 'package:playchess2earn/src/core/utils/providers/file_saver.dart';
import 'package:playchess2earn/src/features/sponsor/application/sponsor_provider.dart';
import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'brand_statement_controller.g.dart';

/// The rows read so far, newest first, and whether the server has more.
class BrandStatementRows {
  const BrandStatementRows({
    required this.rows,
    required this.hasMore,
    this.nextCursor,
    this.isLoadingMore = false,
  });

  final List<SponsorStatementRow> rows;

  /// The token the next page is asked for with, straight from the server.
  final String? nextCursor;
  final bool hasMore;
  final bool isLoadingMore;

  BrandStatementRows copyWith({
    List<SponsorStatementRow>? rows,
    String? nextCursor,
    bool? hasMore,
    bool? isLoadingMore,
  }) => BrandStatementRows(
    rows: rows ?? this.rows,
    nextCursor: nextCursor ?? this.nextCursor,
    hasMore: hasMore ?? this.hasMore,
    isLoadingMore: isLoadingMore ?? this.isLoadingMore,
  );
}

/// A brand's money statement for one campaign filter.
///
/// One instance per `(slug, campaignId)`: choosing another campaign is a new
/// provider and so a fresh read from the top, with nothing of the old filter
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
      hasMore: first.hasMore,
      nextCursor: first.nextCursor,
    );
  }

  /// Fetches the next page, and says whether it arrived.
  ///
  /// The next page is asked for with the cursor the last one carried, so the
  /// rows simply append: the server cannot hand back a row already on screen,
  /// and two movements identical down to the millisecond are two rows rather
  /// than a repeat to be guessed at. This used to drop the longest tail of
  /// what was held that the new page opened with again, which was a guess, and
  /// one that threw away a genuine duplicate (EG-633).
  ///
  /// The filter may change while the page is in flight, which lets this
  /// controller go, so nothing is written after the await unless it is still
  /// alive. A failed page leaves what is on screen alone, and Load more is
  /// still there to try again.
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
        after: current.nextCursor,
      );

      // The screen was left while the page loaded. Nothing to show it to, and
      // nothing failed.
      if (!ref.mounted) return true;

      state = AsyncData(
        BrandStatementRows(
          rows: [...current.rows, ...next.items],
          hasMore: next.hasMore,
          nextCursor: next.nextCursor,
        ),
      );

      return true;
    } on Object {
      if (ref.mounted) state = AsyncData(current);

      return false;
    }
  }

  /// Fetches the server's CSV and hands it to the platform as a file.
  ///
  /// Returns whether the server stopped at its ceiling, so the caller can say
  /// so: a file that is quietly not the whole statement is worse than a short
  /// one that admits it, because it is opened to reconcile real books.
  Future<bool> downloadCsv() async {
    // Taken before the await: the screen may be left while the file loads.
    final save = ref.read(fileSaverProvider);

    final csv = await ref.read(getBrandStatementCsvUseCaseProvider)(
      slug,
      campaignId: campaignId,
    );

    await save(
      filename: statementFilename(slug, campaignId),
      text: csv.text,
      mimeType: 'text/csv',
    );

    return csv.isTruncated;
  }
}

/// `nordwing-statement.csv`, or `nordwing-statement-7.csv` for one campaign —
/// the name the server's own download would carry.
String statementFilename(String slug, int? campaignId) =>
    '$slug-statement${campaignId == null ? '' : '-$campaignId'}.csv';
