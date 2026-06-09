<script setup>
import { ref, computed, onMounted, onUnmounted, inject } from 'vue';
import wordData from '../data/data.json';

const audioBaseUrl = inject('audioBaseUrl');

// 当前章节索引
const currentChapterIndex = ref(0);
// 当前单词索引
const currentWordIndex = ref(0);
// 是否显示答案
const showAnswer = ref(false);
// 是否显示章节选择弹窗
const showChapterModal = ref(false);
// 是否正在听写模式
const isDictationMode = ref(false);
// 听写倒计时
const dictationCountdown = ref(0);
// 听写单词
const dictationWord = ref('');
// 学习进度
const learningProgress = ref({});
// 音频对象
const audioRef = ref(null);
// 是否正在播放
const isPlaying = ref(false);

// 获取所有章节
const chapters = computed(() => {
  const chapterMap = {};
  wordData.forEach(word => {
    if (!chapterMap[word.chapter]) {
      chapterMap[word.chapter] = {
        chapter: word.chapter,
        chapterName: word.chapterName,
        wordCount: 0
      };
    }
    chapterMap[word.chapter].wordCount++;
  });
  return Object.values(chapterMap);
});

// 当前章节
const currentChapter = computed(() => chapters.value[currentChapterIndex.value]);

// 当前章节的单词列表
const currentChapterWords = computed(() => {
  return wordData.filter(word => word.chapter === currentChapter.value.chapter);
});

// 当前单词
const currentWord = computed(() => {
  return currentChapterWords.value[currentWordIndex.value];
});

// 学习进度百分比
const progressPercent = computed(() => {
  const chapterProgress = learningProgress.value[currentChapter.value.chapter] || 0;
  return Math.round((chapterProgress / currentChapterWords.value.length) * 100);
});

// 获取词性中文说明
const getPartOfSpeechCN = (pos) => {
  const posMap = {
    'adj.': '(形容词)',
    'v.': '(动词)',
    'n.': '(名词)',
    'adv.': '(副词)',
    'prep.': '(介词)',
    'conj.': '(连词)',
    'pron.': '(代词)',
    'v./n.': '(动词/名词)',
    'adj./n.': '(形容词/名词)',
    'n./v.': '(名词/动词)',
    'adj./v.': '(形容词/动词)',
    'adj./adv.': '(形容词/副词)',
    'n./adj.': '(名词/形容词)',
    'v./adj.': '(动词/形容词)'
  };
  return posMap[pos] || `(${pos})`;
};

// 语音播放队列
const audioQueue = ref([]);
const isProcessingQueue = ref(false);

// 获取英语语音
const getEnglishVoice = () => {
  if (!('speechSynthesis' in window)) return null;
  
  const voices = speechSynthesis.getVoices();
  const englishVoices = voices.filter(voice => 
    voice.lang.startsWith('en-') || voice.lang === 'en'
  );
  
  const localVoice = englishVoices.find(v => v.localService);
  return localVoice || englishVoices[0] || null;
};

// 播放单词发音（使用队列机制）
const playAudio = (word) => {
  if (!word) return;
  
  // 添加到队列
  audioQueue.value.push(word);
  
  // 如果不在处理队列，开始处理
  if (!isProcessingQueue.value) {
    processAudioQueue();
  }
};

// 处理音频队列
const processAudioQueue = async () => {
  // 标记正在处理
  isProcessingQueue.value = true;
  
  while (audioQueue.value.length > 0) {
    // 设置播放状态
    isPlaying.value = true;
    
    const word = audioQueue.value.shift();
    
    // 使用延迟确保语音合成器就绪
    await delay(20);
    
    if ('speechSynthesis' in window) {
      await speakWord(word).catch(() => {
        // 失败时尝试蜂鸣声
        playBeep();
      });
    } else {
      playBeep();
    }
  }
  
  // 队列处理完毕
  isPlaying.value = false;
  isProcessingQueue.value = false;
};

// 语音合成核心函数（兼容移动设备）
const speakWord = (word) => {
  return new Promise((resolve, reject) => {
    // 检查浏览器支持
    if (!('speechSynthesis' in window)) {
      reject(new Error('浏览器不支持语音合成'));
      return;
    }
    
    // 移动设备特殊处理
    const isMobile = /iPhone|iPad|iPod|Android/i.test(navigator.userAgent);
    
    // 等待语音列表加载（最多等待3秒）
    const waitForVoices = (resolveVoices) => {
      const voices = speechSynthesis.getVoices();
      if (voices.length > 0) {
        resolveVoices(voices);
        return;
      }
      
      let attempts = 0;
      const maxAttempts = 30; // 最多等待3秒
      const interval = setInterval(() => {
        attempts++;
        const currentVoices = speechSynthesis.getVoices();
        if (currentVoices.length > 0 || attempts >= maxAttempts) {
          clearInterval(interval);
          resolveVoices(currentVoices);
        }
      }, 100);
    };
    
    waitForVoices((voices) => {
      // 检查语音列表
      if (voices.length === 0) {
        console.warn('警告: 系统中未找到语音合成引擎');
        reject(new Error('未找到语音合成引擎'));
        return;
      }
      
      // 移动设备兼容性处理
      if (isMobile) {
        // iOS需要取消之前的语音
        speechSynthesis.cancel();
        
        // 短暂延迟确保语音合成器就绪
        setTimeout(() => {
          trySpeak(word, voices, resolve, reject);
        }, 100);
      } else {
        trySpeak(word, voices, resolve, reject);
      }
    });
  });
};

// 实际执行语音合成的函数
const trySpeak = (word, voices, resolve, reject) => {
  const englishVoice = getEnglishVoice();
  const utterance = new SpeechSynthesisUtterance(word);
  
  // 移动设备兼容性设置
  utterance.lang = 'en-US';
  utterance.rate = 0.8;  // 移动设备使用较慢语速
  utterance.pitch = 1;
  utterance.volume = 1;
  
  // 设置语音（兼容不同浏览器）
  if (englishVoice) {
    utterance.voice = englishVoice;
  } else {
    // 如果找不到英语语音，尝试使用默认语音
    console.warn('未找到英语语音，使用默认语音');
  }
  
  let completed = false;
  let timeout = null;
  
  // 设置超时（防止无限等待）
  timeout = setTimeout(() => {
    if (!completed) {
      completed = true;
      utterance.removeEventListener('end', handleEnd);
      utterance.removeEventListener('error', handleError);
      speechSynthesis.cancel();
      reject(new Error('语音合成超时'));
    }
  }, 10000); // 10秒超时
  
  const handleEnd = () => {
    if (completed) return;
    completed = true;
    clearTimeout(timeout);
    utterance.removeEventListener('end', handleEnd);
    utterance.removeEventListener('error', handleError);
    console.log('语音合成完成:', word);
    resolve();
  };
  
  const handleError = (e) => {
    if (completed) return;
    completed = true;
    clearTimeout(timeout);
    utterance.removeEventListener('end', handleEnd);
    utterance.removeEventListener('error', handleError);
    console.error('语音合成失败:', e);
    
    // 移动设备常见错误处理
    if (e.error === 'interrupted') {
      console.warn('语音被中断，可能是移动设备限制');
    } else if (e.error === 'not-allowed') {
      console.error('浏览器不允许语音合成，可能需要用户授权');
    }
    reject(e);
  };
  
  utterance.addEventListener('end', handleEnd);
  utterance.addEventListener('error', handleError);
  
  try {
    // 移动设备需要用户交互才能播放
    speechSynthesis.speak(utterance);
    
    // iOS特殊处理：需要保持语音合成器活跃
    if (/iPhone|iPad|iPod/i.test(navigator.userAgent)) {
      const resumeInterval = setInterval(() => {
        if (speechSynthesis.paused) {
          speechSynthesis.resume();
        }
        if (completed) {
          clearInterval(resumeInterval);
        }
      }, 100);
    }
  } catch (e) {
    clearTimeout(timeout);
    console.error('speak调用失败:', e);
    reject(e);
  }
};

// 延迟函数
const delay = (ms) => new Promise(resolve => setTimeout(resolve, ms));

// 停止语音合成
const stopAudio = () => {
  audioQueue.value = [];
  isProcessingQueue.value = false;
  isPlaying.value = false;
  
  if ('speechSynthesis' in window) {
    speechSynthesis.cancel();
  }
};

// 播放蜂鸣声（备用反馈）
const playBeep = () => {
  try {
    const audioContext = new (window.AudioContext || window.webkitAudioContext)();
    const oscillator = audioContext.createOscillator();
    const gainNode = audioContext.createGain();
    
    oscillator.connect(gainNode);
    gainNode.connect(audioContext.destination);
    
    oscillator.frequency.value = 800;
    oscillator.type = 'sine';
    
    gainNode.gain.setValueAtTime(0.3, audioContext.currentTime);
    gainNode.gain.exponentialRampToValueAtTime(0.01, audioContext.currentTime + 0.1);
    
    oscillator.start(audioContext.currentTime);
    oscillator.stop(audioContext.currentTime + 0.1);
  } catch (e) {
    console.error('蜂鸣声播放失败:', e);
  }
};

// 播放当前单词
const playCurrentWord = () => {
  playAudio(currentWord.value?.word);
};

// 上一个单词
const prevWord = () => {
  if (currentWordIndex.value > 0) {
    currentWordIndex.value--;
    showAnswer.value = false;
  }
};

// 下一个单词
const nextWord = () => {
  if (currentWordIndex.value < currentChapterWords.value.length - 1) {
    currentWordIndex.value++;
    showAnswer.value = false;
    // 更新学习进度
    updateProgress();
  }
};

// 切换到指定单词
const goToWord = (index) => {
  currentWordIndex.value = index;
  showAnswer.value = false;
  updateProgress();
};

// 更新学习进度
const updateProgress = () => {
  const chapter = currentChapter.value.chapter;
  const learned = Math.max(learningProgress.value[chapter] || 0, currentWordIndex.value + 1);
  learningProgress.value[chapter] = learned;
  localStorage.setItem('wordLearningProgress', JSON.stringify(learningProgress.value));
};

// 切换章节
const switchChapter = (index) => {
  currentChapterIndex.value = index;
  currentWordIndex.value = 0;
  showAnswer.value = false;
  showChapterModal.value = false;
};

// 开始听写模式
let dictationTimer = null;
const startDictation = () => {
  if (currentChapterWords.value.length === 0) return;
  
  isDictationMode.value = true;
  showAnswer.value = true;
  
  let wordIndex = 0;
  
  const startDictationRound = () => {
    if (wordIndex >= currentChapterWords.value.length) {
      isDictationMode.value = false;
      dictationWord.value = '';
      return;
    }
    
    const word = currentChapterWords.value[wordIndex];
    dictationWord.value = word.word;
    
    // 播放单词发音
    setTimeout(() => {
      playAudio(word.word);
    }, 300);
    
    dictationCountdown.value = 5;
    wordIndex++;
    
    // 清除旧的定时器，避免多个定时器同时运行
    if (dictationTimer) {
      clearInterval(dictationTimer);
      dictationTimer = null;
    }
    
    dictationTimer = setInterval(() => {
      dictationCountdown.value--;
      if (dictationCountdown.value <= 0) {
        clearInterval(dictationTimer);
        setTimeout(startDictationRound, 500);
      }
    }, 1000);
  };
  
  startDictationRound();
};

// 停止听写模式
const stopDictation = () => {
  isDictationMode.value = false;
  dictationWord.value = '';
  dictationCountdown.value = 0;
  
  if (dictationTimer) {
    clearInterval(dictationTimer);
    dictationTimer = null;
  }
  
  // 停止语音合成
  stopAudio();
};

// 初始化学习进度
const initProgress = () => {
  const saved = localStorage.getItem('wordLearningProgress');
  if (saved) {
    learningProgress.value = JSON.parse(saved);
  }
};

// 语音列表变化处理函数
const handleVoicesChanged = () => {
  console.log('语音列表加载完成:', speechSynthesis.getVoices().length, '个语音可用');
};

onMounted(() => {
  initProgress();
  
  // 初始化语音合成器
  if ('speechSynthesis' in window) {
    // 添加语音列表变化监听
    speechSynthesis.addEventListener('voiceschanged', handleVoicesChanged);
    
    // 立即尝试获取语音列表
    if (speechSynthesis.getVoices().length > 0) {
      handleVoicesChanged();
    }
  }
});

onUnmounted(() => {
  // 清理语音合成事件监听器
  if ('speechSynthesis' in window) {
    speechSynthesis.removeEventListener('voiceschanged', handleVoicesChanged);
  }
  
  // 清理听写定时器
  if (dictationTimer) {
    clearInterval(dictationTimer);
    dictationTimer = null;
  }
  
  // 停止语音合成
  stopAudio();
});
</script>

<template>
  <div class="learning-container">
    <!-- 顶部导航栏 -->
    <header class="header">
      <div class="header-content">
        <div class="logo-section">
          <div class="logo">
            <span class="logo-icon">📚</span>
            <span class="logo-text">IELTS Advanced</span>
          </div>
          <span class="subtitle">雅思英语高阶版</span>
        </div>
        <button class="chapter-btn" @click="showChapterModal = true">
          <span class="chapter-label">课时</span>
          <span class="chapter-value">{{ currentChapter.chapter }}</span>
          <span class="chapter-arrow">▼</span>
        </button>
      </div>
      
      <!-- 进度条 -->
      <div class="progress-section">
        <div class="progress-info">
          <span class="progress-label">学习进度</span>
          <span class="progress-text">{{ currentChapter.chapterName }}</span>
        </div>
        <div class="progress-bar-container">
          <div class="progress-bar" :style="{ width: progressPercent + '%' }"></div>
        </div>
        <div class="progress-percent">{{ progressPercent }}%</div>
      </div>
    </header>

    <!-- 单词卡片区域 -->
    <main class="main-content">
      <div class="word-card" :class="{ 'show-answer': showAnswer }">
        <!-- 词性和音标 -->
        <div class="word-header">
          <span class="part-of-speech">{{ currentWord?.partOfSpeech }} {{ getPartOfSpeechCN(currentWord?.partOfSpeech) }}</span>
          <button class="audio-btn" @click="playCurrentWord" :class="{ playing: isPlaying }">
            <span class="audio-icon">{{ isPlaying ? '🔊' : '🔈' }}</span>
          </button>
        </div>
        
        <!-- 单词 -->
        <div class="word-display">
          <span class="word-text">{{ currentWord?.word }}</span>
        </div>
        
        <!-- 音标 -->
        <div class="phonetic-display">
          <span class="phonetic-text">{{ currentWord?.phonetic }}</span>
        </div>
        
        <!-- 答案区域 -->
        <div class="answer-section">
          <button v-if="!showAnswer" class="reveal-btn" @click="showAnswer = true">
            <span class="reveal-icon">👀</span>
            <span class="reveal-text">查看答案</span>
          </button>
          <div v-else class="answer-content">
            <span class="answer-text">{{ currentWord?.meaning }}</span>
          </div>
        </div>
        
        <!-- 导航按钮 -->
        <div class="nav-buttons">
          <button class="nav-btn prev-btn" :class="{ disabled: currentWordIndex === 0 }" @click="prevWord">
            <span class="nav-icon">◀</span>
            <span class="nav-text">上一个</span>
          </button>
          <button class="nav-btn next-btn" :class="{ disabled: currentWordIndex === currentChapterWords.length - 1 }" @click="nextWord">
            <span class="nav-text">下一个</span>
            <span class="nav-icon">▶</span>
          </button>
        </div>
        
        <!-- 听写按钮 -->
        <div class="dictation-section">
          <button v-if="!isDictationMode" class="dictation-btn" @click="startDictation">
            <span class="dictation-icon">🎧</span>
            <span class="dictation-text">开始听写</span>
          </button>
          <div v-else class="dictation-mode">
            <div class="dictation-word">{{ dictationWord }}</div>
            <div class="dictation-countdown">{{ dictationCountdown }}s</div>
            <button class="stop-btn" @click="stopDictation">停止听写</button>
          </div>
        </div>
      </div>
    </main>

    <!-- 单词列表 -->
    <section class="word-list-section">
      <div class="section-header">
        <span class="section-title">📖 本课时单词列表</span>
        <span class="word-count">{{ currentWordIndex + 1 }} / {{ currentChapterWords.length }}</span>
      </div>
      <div class="word-list">
        <div 
          v-for="(word, index) in currentChapterWords" 
          :key="index"
          class="word-item"
          :class="{ 
            active: index === currentWordIndex,
            learned: (learningProgress[word.chapter] || 0) > index
          }"
          @click="goToWord(index)"
        >
          <span class="word-item-number">{{ index + 1 }}</span>
          <span class="word-item-text">{{ word.word }}</span>
          <span v-if="index === currentWordIndex" class="word-item-indicator">●</span>
        </div>
      </div>
    </section>

    <!-- 章节选择弹窗 -->
    <div v-if="showChapterModal" class="modal-overlay" @click="showChapterModal = false">
      <div class="modal-content" @click.stop>
        <div class="modal-header">
          <span class="modal-title">📚 选择课时</span>
          <button class="modal-close" @click="showChapterModal = false">✕</button>
        </div>
        <div class="modal-body">
          <div 
            v-for="(chapter, index) in chapters" 
            :key="chapter.chapter"
            class="chapter-item"
            :class="{ active: index === currentChapterIndex }"
            @click="switchChapter(index)"
          >
            <div class="chapter-info">
              <span class="chapter-number">课时 {{ chapter.chapter }}</span>
              <span class="chapter-name">{{ chapter.chapterName }}</span>
            </div>
            <div class="chapter-meta">
              <span class="chapter-count">{{ chapter.wordCount }} 词</span>
              <span v-if="learningProgress[chapter.chapter]" class="chapter-progress">
                已学 {{ learningProgress[chapter.chapter] }} 词
              </span>
            </div>
          </div>
        </div>
      </div>
    </div>
  </div>
</template>

<style scoped>
.learning-container {
  min-height: 100vh;
  padding: 15px;
  box-sizing: border-box;
}

/* 头部样式 */
.header {
  background: linear-gradient(180deg, rgba(30, 41, 59, 0.98) 0%, rgba(15, 23, 42, 0.95) 100%);
  border-radius: 20px;
  padding: 24px;
  margin-bottom: 16px;
  box-shadow: 0 8px 32px rgba(0, 0, 0, 0.3);
  border: 1px solid rgba(255, 255, 255, 0.1);
}

.header-content {
  display: flex;
  justify-content: space-between;
  align-items: center;
  margin-bottom: 20px;
}

.logo-section {
  display: flex;
  flex-direction: column;
}

.logo {
  display: flex;
  align-items: center;
  gap: 10px;
}

.logo-icon {
  font-size: 32px;
}

.logo-text {
  font-size: 24px;
  font-weight: bold;
  color: #c9a962;
  font-family: 'Georgia', serif;
  letter-spacing: 1px;
}

.subtitle {
  font-size: 14px;
  color: #9ca3af;
  margin-top: 2px;
}

.chapter-btn {
  display: flex;
  align-items: center;
  gap: 6px;
  background: linear-gradient(135deg, #c9a962 0%, #b8944d 100%);
  padding: 12px 20px;
  border-radius: 12px;
  border: none;
  cursor: pointer;
  box-shadow: 0 4px 16px rgba(201, 169, 98, 0.4);
}

.chapter-label {
  font-size: 14px;
  color: #1a1a2e;
}

.chapter-value {
  font-size: 22px;
  font-weight: bold;
  color: #1a1a2e;
}

.chapter-arrow {
  font-size: 14px;
  color: #1a1a2e;
}

/* 进度条样式 */
.progress-section {
  display: flex;
  align-items: center;
  gap: 12px;
}

.progress-info {
  display: flex;
  flex-direction: column;
  min-width: 90px;
}

.progress-label {
  font-size: 12px;
  color: #6b7280;
}

.progress-text {
  font-size: 14px;
  color: #e5e7eb;
  font-weight: 500;
}

.progress-bar-container {
  flex: 1;
  height: 8px;
  background: rgba(255, 255, 255, 0.1);
  border-radius: 4px;
  overflow: hidden;
}

.progress-bar {
  height: 100%;
  background: linear-gradient(90deg, #c9a962 0%, #d4b87a 100%);
  border-radius: 4px;
  transition: width 0.3s ease;
}

.progress-percent {
  font-size: 18px;
  font-weight: bold;
  color: #c9a962;
  min-width: 45px;
  text-align: right;
}

/* 主内容区域 */
.main-content {
  margin-bottom: 16px;
}

.word-card {
  background: linear-gradient(135deg, rgba(30, 41, 59, 0.98) 0%, rgba(15, 23, 42, 0.98) 100%);
  border-radius: 20px;
  padding: 36px 24px;
  box-shadow: 0 8px 32px rgba(0, 0, 0, 0.3);
  border: 1px solid rgba(201, 169, 98, 0.3);
  position: relative;
  overflow: hidden;
}

.word-card::before {
  content: '';
  position: absolute;
  top: 0;
  left: 0;
  right: 0;
  height: 3px;
  background: linear-gradient(90deg, #c9a962 0%, #d4b87a 50%, #c9a962 100%);
}

.word-header {
  display: flex;
  justify-content: space-between;
  align-items: center;
  margin-bottom: 28px;
}

.part-of-speech {
  font-size: 18px;
  color: #c9a962;
  font-weight: 500;
  font-family: 'Georgia', serif;
}

.audio-btn {
  width: 56px;
  height: 56px;
  background: linear-gradient(135deg, #c9a962 0%, #b8944d 100%);
  border-radius: 50%;
  border: none;
  cursor: pointer;
  display: flex;
  align-items: center;
  justify-content: center;
  box-shadow: 0 4px 16px rgba(201, 169, 98, 0.4);
  transition: all 0.2s ease;
}

.audio-btn:hover {
  transform: scale(1.05);
}

.audio-btn:active {
  transform: scale(0.95);
}

.audio-btn.playing {
  animation: pulse 0.5s ease-in-out infinite;
}

@keyframes pulse {
  0%, 100% { transform: scale(1); }
  50% { transform: scale(1.08); }
}

.audio-icon {
  font-size: 24px;
}

.word-display {
  text-align: center;
  margin-bottom: 20px;
}

.word-text {
  font-size: 48px;
  font-weight: bold;
  color: #f9fafb;
  font-family: 'Georgia', serif;
  letter-spacing: 2px;
}

.phonetic-display {
  text-align: center;
  margin-bottom: 32px;
}

.phonetic-text {
  font-size: 22px;
  color: #9ca3af;
  font-family: 'Georgia', serif;
}

.answer-section {
  text-align: center;
  margin-bottom: 32px;
}

.reveal-btn {
  background: linear-gradient(135deg, #3b82f6 0%, #2563eb 100%);
  padding: 16px 40px;
  border-radius: 12px;
  border: none;
  cursor: pointer;
  display: inline-flex;
  align-items: center;
  gap: 10px;
  box-shadow: 0 4px 16px rgba(59, 130, 246, 0.4);
  transition: transform 0.2s ease;
}

.reveal-btn:hover {
  transform: scale(1.02);
}

.reveal-btn:active {
  transform: scale(0.98);
}

.reveal-icon {
  font-size: 20px;
}

.reveal-text {
  font-size: 22px;
  color: white;
  font-weight: 500;
}

.answer-content {
  padding: 20px;
  background: rgba(201, 169, 98, 0.1);
  border-radius: 12px;
  border: 1px solid rgba(201, 169, 98, 0.3);
}

.answer-text {
  font-size: 26px;
  color: #c9a962;
  font-weight: 500;
}

.nav-buttons {
  display: flex;
  justify-content: space-between;
  gap: 16px;
  margin-bottom: 28px;
}

.nav-btn {
  flex: 1;
  display: flex;
  align-items: center;
  justify-content: center;
  gap: 8px;
  padding: 20px;
  border-radius: 12px;
  border: none;
  cursor: pointer;
  font-size: 22px;
  font-weight: 500;
  transition: all 0.2s ease;
}

.prev-btn {
  background: rgba(107, 114, 128, 0.3);
  color: #9ca3af;
}

.prev-btn:not(.disabled):hover {
  background: rgba(107, 114, 128, 0.5);
}

.prev-btn:not(.disabled):active {
  transform: scale(0.98);
}

.next-btn {
  background: linear-gradient(135deg, #c9a962 0%, #b8944d 100%);
  color: #1a1a2e;
  box-shadow: 0 4px 16px rgba(201, 169, 98, 0.4);
}

.next-btn:not(.disabled):hover {
  transform: scale(1.02);
}

.next-btn:not(.disabled):active {
  transform: scale(0.98);
}

.nav-btn.disabled {
  opacity: 0.4;
  cursor: not-allowed;
}

.nav-icon {
  font-size: 18px;
}

.dictation-section {
  text-align: center;
}

.dictation-btn {
  background: linear-gradient(135deg, #10b981 0%, #059669 100%);
  padding: 20px 50px;
  border-radius: 12px;
  border: none;
  cursor: pointer;
  display: inline-flex;
  align-items: center;
  gap: 10px;
  box-shadow: 0 4px 16px rgba(16, 185, 129, 0.4);
  transition: transform 0.2s ease;
}

.dictation-btn:hover {
  transform: scale(1.02);
}

.dictation-btn:active {
  transform: scale(0.98);
}

.dictation-icon {
  font-size: 24px;
}

.dictation-text {
  font-size: 24px;
  color: white;
  font-weight: 500;
}

.dictation-mode {
  display: flex;
  flex-direction: column;
  align-items: center;
  gap: 12px;
  padding: 20px;
  background: rgba(16, 185, 129, 0.1);
  border-radius: 12px;
  border: 1px solid rgba(16, 185, 129, 0.3);
}

.dictation-word {
  font-size: 36px;
  font-weight: bold;
  color: #10b981;
  font-family: 'Georgia', serif;
}

.dictation-countdown {
  font-size: 40px;
  font-weight: bold;
  color: #ef4444;
  animation: countdown-pulse 1s ease-in-out infinite;
}

@keyframes countdown-pulse {
  0%, 100% { transform: scale(1); }
  50% { transform: scale(1.1); }
}

.stop-btn {
  background: rgba(239, 68, 68, 0.8);
  padding: 12px 28px;
  border-radius: 10px;
  border: none;
  cursor: pointer;
  color: white;
  font-size: 22px;
  font-weight: 500;
}

.stop-btn:hover {
  background: rgba(239, 68, 68, 1);
}

/* 单词列表区域 */
.word-list-section {
  background: linear-gradient(180deg, rgba(30, 41, 59, 0.98) 0%, rgba(15, 23, 42, 0.95) 100%);
  border-radius: 20px;
  padding: 24px;
  box-shadow: 0 8px 32px rgba(0, 0, 0, 0.3);
  border: 1px solid rgba(255, 255, 255, 0.1);
}

.section-header {
  display: flex;
  justify-content: space-between;
  align-items: center;
  margin-bottom: 20px;
}

.section-title {
  font-size: 22px;
  font-weight: bold;
  color: #f9fafb;
  font-family: 'Georgia', serif;
}

.word-count {
  font-size: 20px;
  color: #c9a962;
}

.word-list {
  max-height: 280px;
  overflow-y: auto;
  padding-right: 6px;
}

.word-list::-webkit-scrollbar {
  width: 4px;
}

.word-list::-webkit-scrollbar-track {
  background: rgba(255, 255, 255, 0.1);
  border-radius: 2px;
}

.word-list::-webkit-scrollbar-thumb {
  background: rgba(201, 169, 98, 0.5);
  border-radius: 2px;
}

.word-item {
  display: flex;
  align-items: center;
  padding: 16px 20px;
  border-radius: 10px;
  margin-bottom: 6px;
  cursor: pointer;
  transition: all 0.2s ease;
  background: rgba(255, 255, 255, 0.02);
}

.word-item:hover {
  background: rgba(255, 255, 255, 0.05);
}

.word-item.active {
  background: rgba(201, 169, 98, 0.2);
  border-left: 3px solid #c9a962;
}

.word-item.learned .word-item-text {
  color: #6b7280;
}

.word-item-number {
  font-size: 16px;
  color: #6b7280;
  margin-right: 12px;
  min-width: 30px;
}

.word-item-text {
  flex: 1;
  font-size: 20px;
  color: #e5e7eb;
  font-family: 'Georgia', serif;
}

.word-item-indicator {
  color: #c9a962;
  font-size: 16px;
}

/* 弹窗样式 */
.modal-overlay {
  position: fixed;
  top: 0;
  left: 0;
  right: 0;
  bottom: 0;
  background: rgba(0, 0, 0, 0.75);
  display: flex;
  align-items: center;
  justify-content: center;
  z-index: 1000;
  padding: 24px;
}

.modal-content {
  background: linear-gradient(180deg, #1e293b 0%, #0f172a 100%);
  border-radius: 20px;
  width: 100%;
  max-width: 500px;
  max-height: 80vh;
  overflow: hidden;
  box-shadow: 0 16px 48px rgba(0, 0, 0, 0.5);
  border: 1px solid rgba(201, 169, 98, 0.3);
}

.modal-header {
  display: flex;
  justify-content: space-between;
  align-items: center;
  padding: 24px;
  border-bottom: 1px solid rgba(255, 255, 255, 0.1);
}

.modal-title {
  font-size: 26px;
  font-weight: bold;
  color: #c9a962;
  font-family: 'Georgia', serif;
}

.modal-close {
  width: 38px;
  height: 38px;
  background: rgba(255, 255, 255, 0.1);
  border-radius: 50%;
  border: none;
  cursor: pointer;
  color: #9ca3af;
  font-size: 18px;
  display: flex;
  align-items: center;
  justify-content: center;
}

.modal-body {
  padding: 12px 24px 24px;
  max-height: 60vh;
  overflow-y: auto;
}

.chapter-item {
  padding: 20px;
  border-radius: 12px;
  margin-bottom: 10px;
  cursor: pointer;
  transition: all 0.2s ease;
  background: rgba(255, 255, 255, 0.02);
}

.chapter-item:hover {
  background: rgba(255, 255, 255, 0.05);
}

.chapter-item.active {
  background: rgba(201, 169, 98, 0.2);
  border: 1px solid rgba(201, 169, 98, 0.3);
}

.chapter-info {
  display: flex;
  align-items: center;
  gap: 12px;
  margin-bottom: 6px;
}

.chapter-number {
  font-size: 22px;
  font-weight: bold;
  color: #c9a962;
  font-family: 'Georgia', serif;
}

.chapter-name {
  font-size: 20px;
  color: #f9fafb;
}

.chapter-meta {
  display: flex;
  justify-content: space-between;
}

.chapter-count {
  font-size: 16px;
  color: #6b7280;
}

.chapter-progress {
  font-size: 16px;
  color: #10b981;
}

/* 响应式适配 */
@media screen and (max-width: 480px) {
  .learning-container {
    padding: 10px;
  }
  
  .header {
    padding: 20px 16px;
    margin-bottom: 12px;
  }
  
  .logo-text {
    font-size: 20px;
  }
  
  .subtitle {
    font-size: 12px;
  }
  
  .chapter-btn {
    padding: 10px 16px;
  }
  
  .word-card {
    padding: 28px 16px;
  }
  
  .word-text {
    font-size: 38px;
  }
  
  .phonetic-text {
    font-size: 18px;
  }
  
  .nav-buttons {
    gap: 12px;
  }
  
  .nav-btn {
    padding: 16px;
    font-size: 18px;
  }
  
  .word-list-section {
    padding: 16px;
  }
  
  .word-item {
    padding: 12px 16px;
  }
}
</style>
