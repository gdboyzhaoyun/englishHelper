# IELTS Helper - 雅思英语单词学习助手

一个专为雅思备考设计的英语单词学习H5应用，采用英伦风界面设计，支持单词朗读、听写练习等功能。

## 🎯 功能特点

### 核心功能
- **单词学习**：展示500+雅思高频单词，包含音标、词性、中文释义
- **语音朗读**：使用Web Speech API实现单词发音，支持英语语音合成
- **听写模式**：自动播放单词发音，间隔5秒进行听写练习
- **学习进度**：自动保存学习进度到localStorage，支持跨会话恢复

### 界面设计
- **英伦风设计**：采用经典英伦配色和字体风格
- **响应式布局**：完美适配手机竖屏显示
- **交互友好**：流畅的动画效果和直观的操作体验

### 学习功能
- **课时切换**：支持多个章节的单词学习
- **上下切换**：方便浏览单词列表
- **中文释义**：点击查看单词中文意思
- **单词列表**：底部展示当前章节所有单词

## 🛠️ 技术栈

### 框架与语言
- **Vue 3** - 渐进式JavaScript框架
- **Vite** - 下一代前端构建工具
- **JavaScript (ES6+)** - 现代JavaScript语法

### 状态管理
- **Pinia** - Vue官方状态管理库
- **localStorage** - 本地存储实现学习进度持久化

### 语音合成
- **Web Speech API** - 浏览器原生语音合成接口
- **语音队列机制** - 确保语音播放顺序和稳定性

### 样式与布局
- **CSS3** - 现代CSS样式和动画
- **响应式设计** - 移动端优先布局

## 📦 项目结构

```
englishsteps-h5/
├── src/
│   ├── components/
│   │   └── WordLearning.vue    # 单词学习核心组件
│   ├── data/
│   │   └── data.json           # 单词数据（500+雅思单词）
│   ├── stores/
│   │   └── learning.js         # Pinia状态管理
│   ├── router/
│   │   └── index.js            # Vue Router配置
│   ├── App.vue                 # 应用根组件
│   ├── main.js                 # 应用入口
│   └── style.css               # 全局样式
├── public/                     # 静态资源
├── index.html                  # HTML模板
├── vite.config.js              # Vite配置
├── vercel.json                 # Vercel部署配置
├── 雅思学习启动助手.ps1        # Windows一键启动脚本
└── package.json                # 项目依赖
```

## 🚀 快速开始

### 环境要求
- Node.js >= 18.0.0
- npm >= 9.0.0

### 安装依赖
```bash
npm install
```

### 开发模式
```bash
npm run dev
```

### 生产构建
```bash
npm run build
```

### 一键启动（Windows）
直接双击运行 `雅思学习启动助手.ps1` 脚本，自动完成：
- 端口检测与冲突处理
- 依赖安装检查
- 开发服务器启动
- 自动打开浏览器

## 📱 使用说明

### 学习单词
1. 点击"播放"按钮听单词发音
2. 点击"上一个"/"下一个"切换单词
3. 点击"查看答案"显示中文释义
4. 使用底部单词列表快速跳转

### 听写练习
1. 点击"听写"按钮开始听写模式
2. 每个单词播放后有5秒时间思考
3. 自动依次播放所有单词
4. 点击任意位置可停止听写

### 课时切换
1. 点击顶部"课程"按钮
2. 在弹窗中选择目标章节
3. 自动切换到对应章节的单词列表

## 🌐 部署方式

### Vercel部署（推荐）
```bash
# 安装Vercel CLI
npm install -g vercel

# 登录Vercel
vercel login

# 部署到生产环境
vercel --prod
```

### 传统服务器部署
```bash
# 构建项目
npm run build

# 将dist文件夹部署到服务器
# 配置Nginx/Apache指向dist目录
```

### GitHub Pages部署
```bash
# 安装gh-pages
npm install -D gh-pages

# 部署
npm run deploy
```

## 🔧 配置说明

### Vite配置
- 开发服务器端口：5173
- 代理配置：支持百度翻译API代理

### 语音合成配置
- 默认语言：英语（en-US）
- 默认语速：0.8
- 超时时间：10秒

## 📝 数据格式

单词数据采用JSON格式存储：

```json
{
  "chapter": 1,
  "chapterName": "学术词汇",
  "words": [
    {
      "word": "abundant",
      "phonetic": "/əˈbʌndənt/",
      "partOfSpeech": "adj.",
      "meaning": "丰富的，充足的"
    }
  ]
}
```

## 📄 许可证

MIT License

## 🤝 贡献

欢迎提交Issue和Pull Request！

---

**版本**：1.0.0  
**最后更新**：2026年6月