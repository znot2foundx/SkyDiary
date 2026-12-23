import diaryTest from './Diary.test';
import weatherTest from './Weather.test';
import chatTest from './Chat.test';
import writingTest from './Writing.test';
import atmosphereTest from './Atmosphere.test';
import reviewTest from './Review.test';
import providerTest from './Provider.test';
import offlineTest from './Offline.test';
import stabilityTest from './Stability.test';

export default function testsuite() {
  diaryTest();
  weatherTest();
  chatTest();
  writingTest();
  atmosphereTest();
  reviewTest();
  providerTest();
  offlineTest();
  stabilityTest();
}
