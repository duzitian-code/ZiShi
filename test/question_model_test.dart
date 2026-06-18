import 'package:flutter_test/flutter_test.dart';
import 'package:zhishi/models/question.dart';

void main() {
  test('evaluates single and multiple choice answers', () {
    const single = Question(content: '题目\nA. 对\nB. 错', type: QuestionType.single, answer: 'A');
    const multiple = Question(content: '题目\nA. 一\nB. 二\nC. 三', type: QuestionType.multiple, answer: 'AC');

    expect(single.evaluate('A'), isTrue);
    expect(single.evaluate('B'), isFalse);
    expect(multiple.evaluate('C,A'), isTrue);
    expect(multiple.evaluate('AB'), isFalse);
  });
}
