import { defineConfig } from 'vitepress'

export default defineConfig({
  lang: 'zh-CN',
  title: 'config-sync',
  description: '软件配置同步与 DBHub 接入文档',
  themeConfig: {
    nav: [
      { text: '首页', link: '/' },
      { text: 'DBHub', link: '/DBHub/DBHub简介' }
    ],
    sidebar: [
      {
        text: 'DBHub',
        items: [
          { text: 'DBHub 简介', link: '/DBHub/DBHub简介' },
          { text: 'DBHub 配置手顺', link: '/DBHub/DBHub配置手顺' },
          { text: 'DBHub 配置内容说明', link: '/DBHub/DBHub配置内容说明' },
          { text: 'Codex 配置手顺', link: '/DBHub/Codex配置手顺' },
          { text: 'DeepSeek-Harness 配置手顺', link: '/DBHub/DeepSeek-Harness配置手顺' }
        ]
      }
    ],
    search: { provider: 'local' },
    outline: { label: '本页目录', level: [2, 3] },
    docFooter: { prev: '上一篇', next: '下一篇' },
    sidebarMenuLabel: '菜单',
    returnToTopLabel: '回到顶部',
    darkModeSwitchLabel: '外观',
    socialLinks: [
      { icon: 'github', link: 'https://github.com/zhangcnafu/config-sync' }
    ]
  }
})
