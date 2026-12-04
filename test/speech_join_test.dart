import 'package:eazotel/common/utils/speech_join.dart';
import 'package:flutter_test/flutter_test.dart';

String run(List<(String, bool)> results, {String start = ''}) {
  final join = SpeechJoin(start);
  var shown = join.text;
  for (final (words, isFinal) in results) {
    shown = join.add(words, isFinal: isFinal);
  }
  return shown;
}

void main() {
  test('real phone log: empty results between parts keep the old words', () {
    final shown = run([
      ('Aaj bolo', false),
      ('Aaj bolo Apne', false),
      ('Aaj bolo Apne Hain', false),
      ('', false),
      ('', false),
      ('my name is', false),
      ('', false),
      ('abhi bhi', false),
      ('', false),
      ('are vah testing', false),
      ('are vah testing kar raha hun', false),
      ('', false),
      ('interview Nahin', false),
      ('interview Nahin', true),
    ]);
    expect(
      shown,
      'Aaj bolo Apne Hain my name is abhi bhi are vah testing kar raha hun '
      'interview Nahin',
    );
  });

  test('new part with no empty result in between', () {
    expect(
      run([
        ('hello I am Sarthak', false),
        ('I', false),
        ('I am a flutter developer', false),
      ]),
      'hello I am Sarthak I am a flutter developer',
    );
  });

  test('growing partials and a final are not doubled', () {
    expect(
      run([
        ('aaj', false),
        ('aaj ka', false),
        ('aaj ka client', false),
        ('aaj ka client', true),
      ]),
      'aaj ka client',
    );
  });

  test('phone that resends the finished part in front', () {
    expect(
      run([
        ('hello', true),
        ('hello my name', false),
        ('hello my name is Sarthak', true),
      ]),
      'hello my name is Sarthak',
    );
  });

  test('spoken words go after the text already typed', () {
    expect(
      run([('call back tomorrow', true)], start: 'Guest asked'),
      'Guest asked call back tomorrow',
    );
  });
}
