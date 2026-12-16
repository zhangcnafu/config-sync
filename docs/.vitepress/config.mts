import { defineConfig } from 'vitepress'

export default defineConfig({
  lang: 'zh-CN',
  title: 'config-sync',
  description: 'DBHub、DeepSeek Harness 与 VSCode 配置同步文档',
  themeConfig: {
    nav: [
      { text: '首页', link: '/' },
      { text: 'config-sync', link: '/DBHub/', activeMatch: '^/(DBHub|dsh|vscode)/' }
    ],
    sidebar: [
      {
        text: 'DBHub',
        link: '/DBHub/',
        items: [
          {
            text: 'DpackWebNew',
            collapsed: false,
            items: [
              { text: 'DBHub 简介', link: '/DBHub/DpackWebNew/DBHub简介' },
              { text: 'DBHub 配置手顺', link: '/DBHub/DpackWebNew/DBHub配置手顺' },
              { text: 'DBHub 配置内容说明', link: '/DBHub/DpackWebNew/DBHub配置内容说明' },
              {
                text: 'stdio 配置',
                link: '/DBHub/DpackWebNew/stdio配置',
                collapsed: false,
                items: [
                  { text: 'Codex 配置手顺', link: '/DBHub/DpackWebNew/Codex配置手顺' },
                  { text: 'DeepSeek-Harness 配置手顺', link: '/DBHub/DpackWebNew/DeepSeek-Harness配置手顺' }
                ]
              },
              { text: '启动 DBHub HTTP 服务器', link: '/DBHub/DpackWebNew/启动DBHubHTTP服务器' }
            ]
          }
        ]
      },
      {
        text: 'DSH',
        items: [
          { text: '配置与同步', link: '/dsh/' }
        ]
      },
      {
        text: 'VSCode',
        items: [
          { text: 'Profile 导入与导出', link: '/vscode/' }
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
