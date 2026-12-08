import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nutri_ai/features/onboarding/domain/profile_models.dart';
import 'package:nutri_ai/features/onboarding/presentation/goal_rate_selector.dart';

import '../helpers/pump.dart';

class _Harness extends StatefulWidget {
  const _Harness();

  @override
  State<_Harness> createState() => _HarnessState();
}

class _HarnessState extends State<_Harness> {
  Goal? goal;
  double rate = 0;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SingleChildScrollView(
      child: GoalRateSelector(
        goal: goal,
        rate: rate,
        onChanged: (g, r) => setState(() {
          goal = g;
          rate = r;
        }),
      ),
    ),
  );
}

void main() {
  Finder rate(double value) => find.byKey(Key('rate_$value'));

  testWidgets('rate options depend on the selected goal', (tester) async {
    await pumpScreen(tester, const _Harness());

    // No goal yet: no rate options.
    expect(rate(0), findsNothing);

    await tester.tap(find.byKey(const Key('goal_lose')));
    await tester.pump();
    expect(rate(0), findsOneWidget);
    expect(rate(0.25), findsOneWidget);
    expect(rate(0.5), findsOneWidget);

    await tester.tap(rate(0.5));
    await tester.pump();
    final state = tester.state<_HarnessState>(find.byType(_Harness));
    expect(state.rate, 0.5);

    // Gain only allows 0 / 0.25 and resets an invalid 0.5 selection.
    await tester.tap(find.byKey(const Key('goal_gain')));
    await tester.pump();
    expect(rate(0), findsOneWidget);
    expect(rate(0.25), findsOneWidget);
    expect(rate(0.5), findsNothing);
    expect(state.goal, Goal.gain);
    expect(state.rate, 0);

    // Maintain: weekly rate is fixed at 0, selector hidden.
    await tester.tap(find.byKey(const Key('goal_maintain')));
    await tester.pump();
    expect(rate(0), findsNothing);
    expect(rate(0.25), findsNothing);
    expect(state.rate, 0);
  });
}
