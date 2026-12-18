import diaryTest from './Diary.test';
import weatherTest from './Weather.test';
import chatTest from './Chat.test';
import writingTest from './Writing.test';

export default function testsuite() {
  diaryTest();
  weatherTest();
  chatTest();
  writingTest();
}
