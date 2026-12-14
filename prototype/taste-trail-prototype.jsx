const V2_FONTS = {
  serif: '"Noto Serif SC", "Songti SC", "STSong", Georgia, serif',
  sans: '-apple-system, "PingFang SC", "Noto Sans SC", sans-serif',
  mono: '"JetBrains Mono", ui-monospace, SFMono-Regular, monospace',
};

const V2_INITIAL_SHOPS = [
  {
    id: 'brisket',
    name: '阿婆老灶牛腩煲',
    area: '静安寺',
    category: '粤菜砂锅',
    price: 58,
    daysAgo: 42,
    visits: 3,
    date: '11月2日',
    status: '必二刷',
    collections: ['我的私藏', '和阿宁的周末饭局'],
    mustOrder: ['柱侯萝卜牛腩煲', '腊味煲仔饭'],
    avoid: ['冰镇芥兰（偏老）'],
    note: '降温天必冲！牛腩炖到一抿就化，汤汁拌饭能干两碗。',
    wikiUpdatedBy: '阿宁 · 2天前更新了必点菜',
    logs: [
      { date: '11月2日', text: '降温夜和阿宁来吃，加了腊味煲仔饭，锅巴很香。' },
      { date: '9月14日', text: '牛腩依旧稳，冰镇芥兰偏老下次别点。' },
    ],
    photo: window.TT_MEDIA.brisket,
  },
  {
    id: 'hotpot',
    name: '老陈记潮汕鲜牛肉',
    area: '虹桥路',
    category: '潮汕火锅',
    price: 88,
    daysAgo: 65,
    visits: 4,
    date: '10月10日',
    status: '必二刷',
    collections: ['公司附近午饭', '和阿宁的周末饭局'],
    mustOrder: ['吊龙', '胸口油', '手打生牛肉丸'],
    avoid: ['炸腐皮（吸油太腻）'],
    note: '清汤牛骨锅底很鲜，不辣星人救星，6 点半后要排队。',
    wikiUpdatedBy: '我 · 10月10日更新',
    logs: [
      { date: '10月10日', text: '四刷，吊龙涮 8 秒最嫩，沙茶酱多加蒜蓉。' },
    ],
    photo: window.TT_MEDIA.hotpot,
  },
  {
    id: 'yakitori',
    name: '炭火屋·鸟金',
    area: '巨鹿路',
    category: '日式烧鸟',
    price: 135,
    daysAgo: 28,
    visits: 2,
    date: '11月16日',
    status: '必二刷',
    collections: ['和阿宁的周末饭局'],
    mustOrder: ['提灯', '紫苏鸡肉棒', '炭烤鸡皮'],
    avoid: ['明太子西葫芦（偏咸）'],
    note: '吧台看师傅炭烤很治愈，提灯爆浆完全不腥，记得提前订位。',
    wikiUpdatedBy: '阿宁 · 11月17日更新',
    logs: [
      { date: '11月16日', text: '坐吧台位氛围最好，紫苏鸡肉棒配生蛋液绝配。' },
    ],
    photo: window.TT_MEDIA.yakitori,
  },
  {
    id: 'nanmen',
    name: '南门小馆',
    area: '襄阳南路',
    category: '本帮家常',
    price: 65,
    daysAgo: 6,
    visits: 0,
    date: '6天前种草',
    status: '想去',
    collections: ['和阿宁的周末饭局'],
    mustOrder: ['响油鳝丝', '草头圈子'],
    avoid: [],
    note: '阿宁收藏的社区老牌本帮菜，听说响油鳝丝很绝，周末去试试。',
    wikiUpdatedBy: '阿宁 · 6天前加入想去',
    logs: [],
    photo: window.TT_MEDIA.croissant,
  },
  {
    id: 'croissant',
    name: '山雀烘焙所',
    area: '愚园路',
    category: '社区咖啡',
    price: 42,
    daysAgo: 11,
    visits: 2,
    date: '12月3日',
    status: '顺路可吃',
    collections: ['我的私藏'],
    mustOrder: ['焦糖海盐可颂', 'Dirty'],
    avoid: ['抹茶巴斯克（偏甜）'],
    note: '周末下午顺路买个可颂配咖啡很舒服，堂食座位少。',
    wikiUpdatedBy: '我 · 12月3日更新',
    logs: [
      { date: '12月3日', text: '下午顺路外带，刚出炉的可颂酥脆。' },
    ],
    photo: window.TT_MEDIA.croissant,
  },
  {
    id: 'fish',
    name: '渝味江湖·老坛酸菜鱼',
    area: '南京西路',
    category: '川渝菜',
    price: 76,
    daysAgo: 19,
    visits: 1,
    date: '11月25日',
    status: '已拔草',
    collections: ['公司附近午饭'],
    mustOrder: ['红糖糍粑'],
    avoid: ['招牌酸菜鱼（偏腥油重）'],
    note: '营销太猛实际一般，吃完口很干，下次别被排队骗了。',
    wikiUpdatedBy: '林舟 · 11月25日更新',
    logs: [
      { date: '11月25日', text: '中午部门聚餐拔草，决策引擎已自动屏蔽。' },
    ],
    photo: window.TT_MEDIA.fish,
  },
];

const V2_COLLECTIONS = [
  { id: '全部', name: '全部食迹', members: ['我'], wiki: false, count: 6, code: '' },
  { id: '我的私藏', name: '我的私藏', members: ['我'], wiki: false, count: 2, code: '' },
  { id: '和阿宁的周末饭局', name: '和阿宁的周末饭局', members: ['我', '阿宁'], wiki: true, count: 4, code: 'TT-WEEKEND-82' },
  { id: '公司附近午饭', name: '公司附近午饭', members: ['我', '林舟', '小夏'], wiki: true, count: 2, code: 'TT-LUNCH-09' },
];

function V2Stamp({ status, t, compact = false }) {
  const isMust = status === '必二刷';
  const isWish = status === '想去';
  const isAvoid = status === '已拔草';
  const style = isMust
    ? { background: t.darkMode ? t.tint : t.cta, color: t.darkMode ? t.primary : '#FFF', border: `1px solid ${t.darkMode ? t.primary : t.cta}` }
    : isWish
    ? { background: 'transparent', color: t.primary, border: `1px dashed ${t.primary}` }
    : isAvoid
    ? { background: t.elevated, color: t.textMuted, border: `1px solid ${t.border}` }
    : { background: t.tint, color: t.secondary, border: `1px solid ${t.border}` };
  return (
    <span style={{
      ...style,
      fontSize: compact ? 11 : 12,
      fontWeight: 700,
      padding: compact ? '2px 7px' : '3px 9px',
      borderRadius: 6,
      letterSpacing: '0.03em',
      display: 'inline-flex',
      alignItems: 'center',
      lineHeight: 1.2,
      flexShrink: 0,
    }}>
      {status}
    </span>
  );
}

function V2DecayBar({ days, status, t }) {
  if (status === '已拔草') return null;
  if (status === '想去') {
    return (
      <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', fontSize: 11, color: t.textMuted }}>
        <span>想吃清单 · 未打卡</span>
        <span style={{ fontFamily: V2_FONTS.mono }}>{days}天前种草</span>
      </div>
    );
  }
  const pct = Math.min(100, Math.round((days / 70) * 100));
  const activeColor = status === '必二刷' ? t.primary : t.secondary;
  return (
    <div style={{ display: 'flex', alignItems: 'center', gap: 8 }}>
      <div style={{ flex: 1, height: 4, background: t.elevated, borderRadius: 99, overflow: 'hidden' }}>
        <div style={{ width: `${pct}%`, height: '100%', background: activeColor, borderRadius: 99 }} />
      </div>
      <span style={{ fontFamily: V2_FONTS.mono, fontSize: 11, color: activeColor, minWidth: 50, textAlign: 'right' }}>
        {days === 0 ? '今天刚去' : `${days}d未去`}
      </span>
    </div>
  );
}

/* 修正后的底部 3 Tab + 全局居中「+ 记一家」主按钮 */
function V2BottomNav({ activeTab, onTab, onOpenLog, t }) {
  const left = { id: 'library', label: '食迹' };
  const mid = { id: 'decide', label: '吃什么' };
  const right = { id: 'mine', label: '我的' };

  const renderTab = (item) => {
    const act = activeTab === item.id;
    return (
      <button
        key={item.id}
        onClick={() => onTab(item.id)}
        style={{
          flex: 1,
          background: 'transparent',
          border: 'none',
          color: act ? t.primary : t.textMuted,
          fontSize: 13,
          fontWeight: act ? 700 : 500,
          cursor: 'pointer',
          display: 'flex',
          flexDirection: 'column',
          alignItems: 'center',
          justifyContent: 'center',
          gap: 3,
          height: '100%',
        }}
      >
        <span>{item.label}</span>
        <span style={{ width: 5, height: 5, borderRadius: 99, background: act ? t.primary : 'transparent' }} />
      </button>
    );
  };

  return (
    <div style={{
      height: 62,
      background: t.canvas,
      borderTop: `1px solid ${t.border}`,
      display: 'flex',
      alignItems: 'center',
      padding: '0 10px',
      flexShrink: 0,
      gap: 4,
    }}>
      {renderTab(left)}
      {renderTab(mid)}
      <button
        onClick={onOpenLog}
        style={{
          background: t.cta,
          color: '#FFF',
          border: 'none',
          borderRadius: 999,
          padding: '9px 15px',
          fontSize: 13,
          fontWeight: 700,
          cursor: 'pointer',
          boxShadow: '0 4px 12px rgba(217,93,36,0.3)',
          flexShrink: 0,
          margin: '0 4px',
        }}
      >
        + 记一家
      </button>
      {renderTab(right)}
    </div>
  );
}

/* 融合列表卡片 */
function V2ShopCard({ shop, onClick, t }) {
  return (
    <div
      onClick={onClick}
      style={{
        background: t.surface,
        border: `1px solid ${t.border}`,
        borderRadius: 15,
        padding: 12,
        cursor: 'pointer',
        boxShadow: t.shadow,
      }}
    >
      <div style={{ display: 'flex', gap: 11, marginBottom: 9 }}>
        <img src={shop.photo} alt={shop.name} style={{ width: 72, height: 72, borderRadius: 11, objectFit: 'cover', flexShrink: 0, display: 'block' }} />
        <div style={{ flex: 1, minWidth: 0 }}>
          <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', gap: 6 }}>
            <div style={{ fontFamily: V2_FONTS.serif, fontSize: 16, fontWeight: 700, color: t.textPrimary, whiteSpace: 'nowrap', overflow: 'hidden', textOverflow: 'ellipsis' }}>
              {shop.name}
            </div>
            <V2Stamp status={shop.status} t={t} compact />
          </div>
          <div style={{ fontFamily: V2_FONTS.mono, fontSize: 11, color: t.textSecondary, marginTop: 4 }}>
            {shop.area} · {shop.category} · ¥{shop.price}{shop.visits > 0 ? ` · ${shop.visits}次` : ''}
          </div>
          <div style={{ fontSize: 12, color: t.textSecondary, marginTop: 5, whiteSpace: 'nowrap', overflow: 'hidden', textOverflow: 'ellipsis' }}>
            “{shop.note}”
          </div>
        </div>
      </div>

      <V2DecayBar days={shop.daysAgo} status={shop.status} t={t} />

      <div style={{ display: 'flex', justifyContent: 'space-between', gap: 8, marginTop: 8, paddingTop: 8, borderTop: `1px solid ${t.border}`, fontSize: 11 }}>
        <span style={{ color: t.primary, fontWeight: 600, whiteSpace: 'nowrap', overflow: 'hidden', textOverflow: 'ellipsis' }}>
          {shop.status === '想去' ? '预想菜：' : '必点：'}{shop.mustOrder.slice(0, 2).join(' / ') || '暂未填写'}
        </span>
        <span style={{ color: t.textMuted, flexShrink: 0 }}>
          {shop.avoid.length > 0 ? `避雷：${shop.avoid[0].split('（')[0]}` : shop.wikiUpdatedBy.split(' · ')[0]}
        </span>
      </div>
    </div>
  );
}

/* 屏 1：食迹（记忆库主屏） */
function V2LibraryScreen({ shops, onSelectShop, onGoDecide, t }) {
  const [col, setCol] = React.useState('全部');
  const [statusFilter, setStatusFilter] = React.useState('全部');

  const filtered = shops.filter((s) => {
    const okCol = col === '全部' || s.collections.includes(col);
    const okSt = statusFilter === '全部' || s.status === statusFilter || (statusFilter === '顺路' && s.status === '顺路可吃');
    return okCol && okSt;
  });

  return (
    <div style={{ flex: 1, overflowY: 'auto', padding: '10px 16px 18px', background: t.canvas }}>
      <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', marginBottom: 13 }}>
        <div style={{ display: 'flex', alignItems: 'center', gap: 9 }}>
          <img src={t.icon} alt="味迹" style={{ width: 30, height: 30, borderRadius: 8, objectFit: 'contain' }} />
          <div>
            <div style={{ fontFamily: V2_FONTS.serif, fontSize: 21, fontWeight: 700, color: t.textPrimary, lineHeight: 1.1 }}>味迹</div>
            <div style={{ fontSize: 11, color: t.textMuted, marginTop: 2 }}>已沉淀 {shops.filter((x) => x.status !== '想去').length + 23} 家 · 想去 {shops.filter((x) => x.status === '想去').length} 家</div>
          </div>
        </div>
        <span style={{ fontSize: 11, color: t.textSecondary, background: t.elevated, padding: '5px 10px', borderRadius: 999 }}>
          按最近打卡
        </span>
      </div>

      {/* 顶部轻决策触发区 */}
      <div onClick={onGoDecide} style={{ background: t.surface, border: `1px solid ${t.border}`, borderRadius: 15, padding: '12px 14px', marginBottom: 13, cursor: 'pointer', boxShadow: t.shadow }}>
        <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', marginBottom: 7 }}>
          <span style={{ fontFamily: V2_FONTS.serif, fontSize: 15, fontWeight: 700, color: t.textPrimary }}>今天这顿吃什么？</span>
          <span style={{ fontSize: 12, fontWeight: 700, color: t.primary }}>优先捞熟店</span>
        </div>
        <div style={{ background: t.elevated, borderRadius: 9, padding: '8px 11px', fontSize: 12, color: t.textSecondary, marginBottom: 8 }}>
          “想吃点热乎的、不辣、人均 60 以内…”
        </div>
        <div style={{ display: 'flex', gap: 6, flexWrap: 'wrap' }}>
          {['降温喝热汤', '40天没去的老店', '和阿宁约饭'].map((chip) => (
            <span key={chip} style={{ background: t.tint, color: t.primary, fontSize: 11, fontWeight: 600, padding: '3px 9px', borderRadius: 999 }}>{chip}</span>
          ))}
        </div>
      </div>

      {/* 集合横滑 */}
      <div style={{ display: 'flex', gap: 7, overflowX: 'auto', marginBottom: 9, paddingBottom: 2 }}>
        {V2_COLLECTIONS.map((c) => {
          const act = col === c.id;
          return (
            <button
              key={c.id}
              onClick={() => setCol(c.id)}
              style={{
                flexShrink: 0,
                background: act ? t.primary : t.elevated,
                color: act ? (t.darkMode ? '#161618' : '#FFF') : t.textSecondary,
                border: 'none',
                borderRadius: 999,
                padding: '6px 11px',
                fontSize: 12,
                fontWeight: act ? 700 : 500,
                cursor: 'pointer',
              }}
            >
              {c.name}{c.members.length > 1 ? ` (${c.members.length}人)` : ''}
            </button>
          );
        })}
      </div>

      {/* 四态筛选栏（含「想去」） */}
      <div style={{ display: 'flex', gap: 13, marginBottom: 12, paddingLeft: 2 }}>
        {['全部', '必二刷', '顺路', '想去', '已拔草'].map((f) => {
          const act = statusFilter === f;
          return (
            <button
              key={f}
              onClick={() => setStatusFilter(f)}
              style={{
                background: 'none',
                border: 'none',
                borderBottom: act ? `2px solid ${t.primary}` : '2px solid transparent',
                padding: '4px 0',
                fontSize: 13,
                fontWeight: act ? 700 : 500,
                color: act ? t.textPrimary : t.textMuted,
                cursor: 'pointer',
              }}
            >{f}</button>
          );
        })}
      </div>

      <div style={{ display: 'flex', flexDirection: 'column', gap: 10 }}>
        {filtered.map((shop) => (
          <V2ShopCard key={shop.id} shop={shop} t={t} onClick={() => onSelectShop(shop)} />
        ))}
      </div>
    </div>
  );
}

/* 屏 2：吃什么（智能决策引擎 · 四层渐进降级 + 3 选 1 矩阵） */
function V2DecideScreen({ shops, onSelectShop, t }) {
  const [scope, setScope] = React.useState('全部集合');
  const [query, setQuery] = React.useState('想吃点热乎的、不辣、人均 60 以内');
  const [activeTags, setActiveTags] = React.useState(['热乎', '不辣', '¥60内']);
  const [pickedIdx, setPickedIdx] = React.useState(0);
  const [blindMsg, setBlindMsg] = React.useState('');
  const [simulateZero, setSimulateZero] = React.useState(false);

  const candidates = shops.filter((s) => s.status === '必二刷' || s.status === '顺路可吃').slice(0, 3);
  const cur = candidates[pickedIdx % candidates.length] || shops[0];
  const wishlistShop = shops.find((s) => s.status === '想去');

  const toggleTag = (tag) => {
    setActiveTags((prev) => (prev.includes(tag) ? prev.filter((x) => x !== tag) : [...prev, tag]));
  };

  return (
    <div style={{ flex: 1, overflowY: 'auto', padding: '10px 16px 18px', background: t.canvas }}>
      <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', marginBottom: 4 }}>
        <div style={{ fontFamily: V2_FONTS.serif, fontSize: 21, fontWeight: 700, color: t.textPrimary }}>今天吃什么</div>
        <button
          onClick={() => setSimulateZero(!simulateZero)}
          style={{
            background: simulateZero ? t.tint : t.elevated,
            color: simulateZero ? t.primary : t.textSecondary,
            border: `1px solid ${simulateZero ? t.primary : t.border}`,
            borderRadius: 999,
            padding: '4px 9px',
            fontSize: 11,
            fontWeight: 600,
            cursor: 'pointer',
          }}
        >
          {simulateZero ? '切回熟店召回' : '预览 0 匹配兜底'}
        </button>
      </div>

      {/* 决策范围 */}
      <div style={{ display: 'flex', gap: 6, marginBottom: 11, overflowX: 'auto' }}>
        {['全部集合', '和阿宁的周末饭局', '公司附近午饭'].map((sc) => (
          <button
            key={sc}
            onClick={() => setScope(sc)}
            style={{
              flexShrink: 0,
              background: scope === sc ? t.tint : 'transparent',
              color: scope === sc ? t.primary : t.textMuted,
              border: `1px solid ${scope === sc ? t.primary : t.border}`,
              borderRadius: 999,
              padding: '3px 9px',
              fontSize: 11,
              fontWeight: 600,
              cursor: 'pointer',
            }}
          >{sc}</button>
        ))}
      </div>

      {/* 自然语言输入 + 快捷标签 */}
      <div style={{ background: t.surface, border: `1px solid ${t.border}`, borderRadius: 14, padding: 11, marginBottom: 12 }}>
        <input
          value={simulateZero ? '想吃云南野生菌火锅、人均 40 以内' : query}
          onChange={(e) => setQuery(e.target.value)}
          style={{ width: '100%', border: 'none', outline: 'none', background: t.elevated, borderRadius: 9, padding: '9px 11px', fontSize: 13, color: t.textPrimary, marginBottom: 8 }}
        />
        <div style={{ display: 'flex', gap: 6, flexWrap: 'wrap' }}>
          {['热乎', '不辣', '¥60内', '2人', '30天+未去'].map((tag) => {
            const act = activeTags.includes(tag);
            return (
              <button
                key={tag}
                onClick={() => toggleTag(tag)}
                style={{
                  background: act ? t.tint : t.elevated,
                  color: act ? t.primary : t.textSecondary,
                  border: act ? `1px solid ${t.primary}` : '1px solid transparent',
                  borderRadius: 999,
                  padding: '4px 9px',
                  fontSize: 11,
                  fontWeight: act ? 600 : 500,
                  cursor: 'pointer',
                }}
              >{tag}</button>
            );
          })}
        </div>
      </div>

      {!simulateZero ? (
        <>
          {/* 方案二 3 选 1 矩阵对比卡 */}
          <div style={{ background: t.surface, border: `1.5px solid ${t.primary}`, borderRadius: 16, padding: 13, boxShadow: t.shadow, marginBottom: 11 }}>
            <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', marginBottom: 9 }}>
              <span style={{ fontFamily: V2_FONTS.serif, fontSize: 15, fontWeight: 700, color: t.primary }}>
                {blindMsg || '熟店召回 · 3 选 1 对比'}
              </span>
              <span style={{ fontFamily: V2_FONTS.mono, fontSize: 10, color: t.textMuted }}>Tier 1–2</span>
            </div>

            <div style={{ display: 'grid', gridTemplateColumns: 'repeat(3, 1fr)', gap: 6, marginBottom: 11 }}>
              {candidates.map((item, i) => {
                const act = i === pickedIdx % candidates.length;
                return (
                  <button
                    key={item.id}
                    onClick={() => { setPickedIdx(i); setBlindMsg(''); }}
                    style={{
                      background: act ? t.tint : t.elevated,
                      border: act ? `1px solid ${t.primary}` : `1px solid ${t.border}`,
                      borderRadius: 10,
                      padding: '7px 7px',
                      textAlign: 'left',
                      cursor: 'pointer',
                    }}
                  >
                    <div style={{ fontFamily: V2_FONTS.serif, fontSize: 12, fontWeight: 700, color: act ? t.primary : t.textPrimary, whiteSpace: 'nowrap', overflow: 'hidden', textOverflow: 'ellipsis' }}>
                      {item.name}
                    </div>
                    <div style={{ fontFamily: V2_FONTS.mono, fontSize: 10, color: t.textSecondary, marginTop: 2 }}>
                      ¥{item.price} · {item.daysAgo}d
                    </div>
                  </button>
                );
              })}
            </div>

            {cur.price > 60 && (
              <div style={{ background: t.elevated, color: t.secondary, fontSize: 11, padding: '4px 9px', borderRadius: 7, marginBottom: 9 }}>
                Tier 2 弹性补充：已放宽预算上限，但属「必二刷」且久未回访
              </div>
            )}

            <div style={{ display: 'flex', gap: 10, marginBottom: 10 }}>
              <img src={cur.photo} alt={cur.name} style={{ width: 80, height: 80, borderRadius: 10, objectFit: 'cover', flexShrink: 0 }} />
              <div style={{ flex: 1, minWidth: 0 }}>
                <div style={{ fontFamily: V2_FONTS.serif, fontSize: 16, fontWeight: 700, color: t.textPrimary }}>{cur.name}</div>
                <div style={{ fontFamily: V2_FONTS.mono, fontSize: 11, color: t.primary, marginTop: 2 }}>
                  {cur.area} · ¥{cur.price}/人 · {cur.daysAgo}天未去
                </div>
                <div style={{ fontSize: 12, color: t.textSecondary, marginTop: 4, lineHeight: 1.45 }}>“{cur.note}”</div>
              </div>
            </div>

            <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: 8, marginBottom: 11 }}>
              <div style={{ background: t.tint, borderRadius: 9, padding: '8px 9px' }}>
                <div style={{ fontSize: 11, fontWeight: 700, color: t.primary, marginBottom: 4 }}>红榜必点</div>
                {cur.mustOrder.slice(0, 2).map((d) => (
                  <div key={d} style={{ fontSize: 12, color: t.textPrimary, lineHeight: 1.35, fontWeight: 500 }}>{d}</div>
                ))}
              </div>
              <div style={{ background: t.elevated, borderRadius: 9, padding: '8px 9px' }}>
                <div style={{ fontSize: 11, fontWeight: 700, color: t.textMuted, marginBottom: 4 }}>黑榜避雷</div>
                {cur.avoid.map((d) => (
                  <div key={d} style={{ fontSize: 12, color: t.textSecondary, lineHeight: 1.35, textDecoration: 'line-through' }}>{d}</div>
                ))}
              </div>
            </div>

            <div style={{ display: 'flex', gap: 8 }}>
              <button onClick={() => onSelectShop(cur)} style={{ flex: 1, background: t.cta, color: '#FFF', border: 'none', borderRadius: 10, padding: '10px 0', fontSize: 13, fontWeight: 700, cursor: 'pointer' }}>
                就去这家
              </button>
              <button onClick={() => { setPickedIdx((i) => (i + 1) % candidates.length); setBlindMsg('盲盒签筒已为你锁定'); }} style={{ background: t.tint, color: t.primary, border: `1px solid ${t.border}`, borderRadius: 10, padding: '10px 14px', fontSize: 13, fontWeight: 600, cursor: 'pointer' }}>
                盲盒再抽
              </button>
            </div>
          </div>

          {/* Tier 3 想吃清单补充 */}
          {wishlistShop && (
            <div onClick={() => onSelectShop(wishlistShop)} style={{ background: t.surface, border: `1px dashed ${t.primary}`, borderRadius: 13, padding: '11px 13px', display: 'flex', justifyContent: 'space-between', alignItems: 'center', cursor: 'pointer' }}>
              <div>
                <div style={{ fontSize: 11, color: t.primary, fontWeight: 600 }}>Tier 3 · 想吃清单新店补充</div>
                <div style={{ fontFamily: V2_FONTS.serif, fontSize: 14, fontWeight: 700, color: t.textPrimary, marginTop: 2 }}>
                  {wishlistShop.name}（{wishlistShop.category} / ¥{wishlistShop.price}）
                </div>
              </div>
              <span style={{ fontSize: 11, color: t.secondary, fontWeight: 600 }}>去看看</span>
            </div>
          )}
        </>
      ) : (
        /* Tier 4：0 匹配外部跳转兜底闭环 */
        <div style={{ background: t.surface, border: `1px solid ${t.border}`, borderRadius: 16, padding: 15 }}>
          <div style={{ fontSize: 11, fontWeight: 700, color: t.primary, marginBottom: 6 }}>Tier 4 · 历史库暂无匹配，为你提供外部探索</div>
          <div style={{ fontFamily: V2_FONTS.serif, fontSize: 17, fontWeight: 700, color: t.textPrimary, marginBottom: 6 }}>试试周边云南菌菇 / 贵州酸汤小馆</div>
          <div style={{ fontSize: 12, color: t.textSecondary, lineHeight: 1.55, marginBottom: 14 }}>
            你的记忆库与想吃清单里暂时没有符合条件的店铺。可以先去外部地图探新店，吃完回到味迹 3 秒入库。
          </div>
          <div style={{ display: 'flex', gap: 8, marginBottom: 12 }}>
            <button style={{ flex: 1, background: t.cta, color: '#FFF', border: 'none', borderRadius: 10, padding: '10px 0', fontSize: 12, fontWeight: 700, cursor: 'pointer' }}>
              去高德搜附近
            </button>
            <button style={{ flex: 1, background: t.elevated, color: t.textPrimary, border: `1px solid ${t.border}`, borderRadius: 10, padding: '10px 0', fontSize: 12, fontWeight: 600, cursor: 'pointer' }}>
              去大众点评搜
            </button>
          </div>
          <div style={{ background: t.tint, borderRadius: 10, padding: '9px 11px', fontSize: 12, color: t.primary, fontWeight: 600 }}>
            探店回来后，顶部将自动提醒「刚探了新店？顺手记进味迹」
          </div>
        </div>
      )}
    </div>
  );
}

/* 屏 3：二级详情页 · 店铺防遗忘档案（无底部 TabBar） */
function V2DetailScreen({ shop, onBack, onCheckin, onConvertWish, t }) {
  const [checkedTip, setCheckedTip] = React.useState(false);
  const [addingDish, setAddingDish] = React.useState(false);
  const [newDish, setNewDish] = React.useState('');

  return (
    <div style={{ flex: 1, overflowY: 'auto', background: t.canvas }}>
      <div style={{ position: 'relative', height: 204 }}>
        <img src={shop.photo} alt={shop.name} style={{ width: '100%', height: '100%', objectFit: 'cover', display: 'block' }} />
        <button
          onClick={onBack}
          style={{
            position: 'absolute',
            top: 12,
            left: 14,
            background: t.darkMode ? 'rgba(22,22,24,0.85)' : 'rgba(250,245,238,0.92)',
            border: `1px solid ${t.border}`,
            borderRadius: 999,
            padding: '6px 12px',
            fontSize: 12,
            fontWeight: 600,
            color: t.textPrimary,
            cursor: 'pointer',
          }}
        >
          返回
        </button>
        <div style={{
          position: 'absolute',
          top: 12,
          right: 14,
          background: t.darkMode ? 'rgba(22,22,24,0.85)' : 'rgba(250,245,238,0.92)',
          border: `1px solid ${t.border}`,
          borderRadius: 999,
          padding: '6px 11px',
          fontSize: 12,
          fontWeight: 600,
          color: t.secondary,
        }}>
          导航到店
        </div>
      </div>

      <div style={{ padding: '14px 16px 26px' }}>
        <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', marginBottom: 6 }}>
          <V2Stamp status={shop.status} t={t} />
          <span style={{ fontFamily: V2_FONTS.mono, fontSize: 11, color: t.textMuted }}>
            {shop.status === '想去' ? shop.date : `上次 ${shop.date} · ${shop.daysAgo === 0 ? '今天' : `${shop.daysAgo}d前`}`}
          </span>
        </div>

        <div style={{ fontFamily: V2_FONTS.serif, fontSize: 23, fontWeight: 700, color: t.textPrimary, marginBottom: 4 }}>{shop.name}</div>
        <div style={{ fontSize: 12, color: t.textSecondary, marginBottom: 12 }}>
          {shop.area} · {shop.category} · 人均 ¥{shop.price} · {shop.visits > 0 ? `累计打卡 ${shop.visits} 次` : '尚未打卡'}
        </div>

        {/* 主行动条：+1 再打卡 或 打卡转正 */}
        {shop.status === '想去' ? (
          <button
            onClick={() => onConvertWish && onConvertWish(shop.id)}
            style={{ width: '100%', background: t.cta, color: '#FFF', border: 'none', borderRadius: 12, padding: '11px 0', fontSize: 13, fontWeight: 700, cursor: 'pointer', marginBottom: 13 }}
          >
            吃过了 · 一键打卡转正为「必二刷」
          </button>
        ) : (
          <button
            onClick={() => { setCheckedTip(true); if (onCheckin) onCheckin(shop.id); }}
            style={{ width: '100%', background: t.cta, color: '#FFF', border: 'none', borderRadius: 12, padding: '11px 0', fontSize: 13, fontWeight: 700, cursor: 'pointer', marginBottom: 13 }}
          >
            {checkedTip ? '已 +1 再打卡（衰减刻度已重置为今天）' : '+1 再打卡（刷新距上次天数）'}
          </button>
        )}

        <div style={{ background: t.surface, border: `1px solid ${t.border}`, borderRadius: 14, padding: 13, marginBottom: 11 }}>
          <div style={{ display: 'flex', justifyContent: 'space-between', fontSize: 11, color: t.textMuted, marginBottom: 6 }}>
            <span>置顶一句话记忆</span>
            <span>{shop.wikiUpdatedBy}</span>
          </div>
          <div style={{ fontFamily: V2_FONTS.serif, fontSize: 15, color: t.textPrimary, lineHeight: 1.6 }}>“{shop.note}”</div>
        </div>

        {/* 红黑榜 + 快速补菜 */}
        <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: 9, marginBottom: 11 }}>
          <div style={{ background: t.tint, borderRadius: 13, padding: 12 }}>
            <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', marginBottom: 7 }}>
              <span style={{ fontSize: 12, fontWeight: 700, color: t.primary }}>红榜必点</span>
              <button onClick={() => setAddingDish(!addingDish)} style={{ background: 'none', border: 'none', fontSize: 11, color: t.primary, fontWeight: 700, cursor: 'pointer', padding: 0 }}>+ 补菜</button>
            </div>
            {shop.mustOrder.map((d) => (
              <div key={d} style={{ fontSize: 13, color: t.textPrimary, marginBottom: 4, fontWeight: 500 }}>{d}</div>
            ))}
            {addingDish && (
              <input
                value={newDish}
                onChange={(e) => setNewDish(e.target.value)}
                placeholder="输入必点菜名"
                style={{ width: '100%', marginTop: 4, background: t.surface, border: `1px solid ${t.border}`, borderRadius: 6, padding: '4px 7px', fontSize: 12, color: t.textPrimary }}
              />
            )}
          </div>
          <div style={{ background: t.elevated, borderRadius: 13, padding: 12 }}>
            <div style={{ fontSize: 12, fontWeight: 700, color: t.textMuted, marginBottom: 7 }}>黑榜避雷</div>
            {shop.avoid.length > 0 ? shop.avoid.map((d) => (
              <div key={d} style={{ fontSize: 13, color: t.textSecondary, marginBottom: 4, textDecoration: 'line-through' }}>{d}</div>
            )) : <div style={{ fontSize: 12, color: t.textMuted }}>暂无避雷菜</div>}
          </div>
        </div>

        {/* 协同 Wiki 所属集合 + 轻量打卡流水 */}
        <div style={{ background: t.surface, border: `1px solid ${t.border}`, borderRadius: 14, padding: 13 }}>
          <div style={{ fontSize: 12, fontWeight: 700, color: t.textPrimary, marginBottom: 8 }}>轻量打卡流水（共 {shop.logs.length} 条）</div>
          {shop.logs.length > 0 ? (
            <div style={{ display: 'flex', flexDirection: 'column', gap: 8 }}>
              {shop.logs.map((lg, i) => (
                <div key={i} style={{ background: t.elevated, borderRadius: 9, padding: '8px 10px' }}>
                  <div style={{ fontFamily: V2_FONTS.mono, fontSize: 10, color: t.primary, marginBottom: 2 }}>{lg.date}</div>
                  <div style={{ fontSize: 12, color: t.textSecondary, lineHeight: 1.45 }}>{lg.text}</div>
                </div>
              ))}
            </div>
          ) : (
            <div style={{ fontSize: 12, color: t.textMuted }}>打卡转正后将在此自动沉淀你的光顾流水。</div>
          )}
        </div>
      </div>
    </div>
  );
}

/* 屏 4：全局「+ 记一家」渐进式单页 Bottom Sheet */
function V2QuickLogSheet({ onClose, onSave, t }) {
  const [name, setName] = React.useState('复兴面馆（定位已关联）');
  const [cat, setCat] = React.useState('本帮面馆');
  const [status, setStatus] = React.useState('必二刷');
  const [mustDish, setMustDish] = React.useState('大排拌面');
  const [avoidDish, setAvoidDish] = React.useState('');
  const [price, setPrice] = React.useState('38');
  const [note, setNote] = React.useState('');

  const handleSave = () => {
    if (onSave) {
      onSave({
        id: 'new-' + Date.now(),
        name: name.replace('（定位已关联）', '').trim() || '未命名小馆',
        area: '襄阳南路',
        category: cat,
        price: Number(price) || 45,
        daysAgo: 0,
        visits: status === '想去' ? 0 : 1,
        date: status === '想去' ? '刚刚种草' : '今天',
        status,
        collections: ['我的私藏'],
        mustOrder: mustDish ? [mustDish] : [],
        avoid: avoidDish ? [avoidDish] : [],
        note: note || '3 秒极简入库，下次来翻红黑榜。',
        wikiUpdatedBy: '我 · 刚刚记录',
        logs: status === '想去' ? [] : [{ date: '今天', text: note || '首次打卡入库。' }],
        photo: window.TT_MEDIA.brisket,
      });
    }
    if (onClose) onClose();
  };

  return (
    <div style={{ position: 'absolute', inset: 0, background: t.scrim, display: 'flex', flexDirection: 'column', justifyContent: 'flex-end', zIndex: 25 }}>
      <div style={{ background: t.surface, borderRadius: '22px 22px 0 0', height: '86%', display: 'flex', flexDirection: 'column', boxShadow: '0 -12px 32px rgba(0,0,0,0.22)' }}>
        <div style={{ width: 38, height: 4, borderRadius: 99, background: t.border, margin: '10px auto 8px' }} />
        <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', padding: '0 18px 10px', borderBottom: `1px solid ${t.border}` }}>
          <button onClick={onClose} style={{ background: 'none', border: 'none', fontSize: 13, color: t.textMuted, cursor: 'pointer', padding: 0 }}>取消</button>
          <span style={{ fontFamily: V2_FONTS.serif, fontSize: 16, fontWeight: 700, color: t.textPrimary }}>记一家</span>
          <button onClick={handleSave} style={{ background: t.cta, color: '#FFF', border: 'none', borderRadius: 999, padding: '6px 14px', fontSize: 12, fontWeight: 700, cursor: 'pointer' }}>
            保存
          </button>
        </div>

        <div style={{ flex: 1, overflowY: 'auto', padding: '13px 18px 22px' }}>
          {/* 上半区：3 项极速必填 */}
          <div style={{ fontSize: 11, fontWeight: 700, color: t.primary, marginBottom: 6 }}>必填 · 定位已匹配附近餐馆（3 秒可存）</div>
          <input
            value={name}
            onChange={(e) => setName(e.target.value)}
            style={{ width: '100%', background: t.elevated, border: 'none', borderRadius: 10, padding: '10px 12px', fontSize: 15, fontWeight: 700, color: t.textPrimary, marginBottom: 11 }}
          />

          <div style={{ fontSize: 11, color: t.textMuted, marginBottom: 6 }}>品类（自动带出，可点选修改）</div>
          <div style={{ display: 'flex', gap: 6, flexWrap: 'wrap', marginBottom: 12 }}>
            {['本帮面馆', '粤菜砂锅', '潮汕火锅', '日式烧鸟', '咖啡甜品'].map((c) => (
              <button
                key={c}
                onClick={() => setCat(c)}
                style={{
                  background: cat === c ? t.tint : t.elevated,
                  color: cat === c ? t.primary : t.textSecondary,
                  border: cat === c ? `1px solid ${t.primary}` : '1px solid transparent',
                  borderRadius: 999,
                  padding: '5px 10px',
                  fontSize: 12,
                  fontWeight: 600,
                  cursor: 'pointer',
                }}
              >{c}</button>
            ))}
          </div>

          <div style={{ fontSize: 11, color: t.textMuted, marginBottom: 6 }}>状态四选一（含先存想去）</div>
          <div style={{ display: 'grid', gridTemplateColumns: 'repeat(4, 1fr)', gap: 6, marginBottom: 15 }}>
            {['必二刷', '顺路可吃', '已拔草', '想去'].map((st) => (
              <button
                key={st}
                onClick={() => setStatus(st)}
                style={{
                  background: status === st ? t.cta : t.elevated,
                  color: status === st ? '#FFF' : t.textSecondary,
                  border: 'none',
                  borderRadius: 9,
                  padding: '9px 2px',
                  fontSize: 12,
                  fontWeight: 700,
                  cursor: 'pointer',
                }}
              >{st === '顺路可吃' ? '顺路' : st}</button>
            ))}
          </div>

          {/* 下半区：免跳转顺手选填区 */}
          <div style={{ borderTop: `1px solid ${t.border}`, paddingTop: 13 }}>
            <div style={{ fontSize: 11, fontWeight: 700, color: t.textMuted, marginBottom: 10 }}>选填 · 顺手记下防遗忘信息（随时可保存）</div>
            <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: 8, marginBottom: 10 }}>
              <div>
                <div style={{ fontSize: 11, color: t.primary, fontWeight: 600, marginBottom: 4 }}>红榜必点菜</div>
                <input
                  value={mustDish}
                  onChange={(e) => setMustDish(e.target.value)}
                  placeholder="如：大排拌面"
                  style={{ width: '100%', background: t.tint, border: 'none', borderRadius: 9, padding: '8px 10px', fontSize: 12, color: t.textPrimary }}
                />
              </div>
              <div>
                <div style={{ fontSize: 11, color: t.textMuted, fontWeight: 600, marginBottom: 4 }}>黑榜避雷菜</div>
                <input
                  value={avoidDish}
                  onChange={(e) => setAvoidDish(e.target.value)}
                  placeholder="没有可留空"
                  style={{ width: '100%', background: t.elevated, border: 'none', borderRadius: 9, padding: '8px 10px', fontSize: 12, color: t.textPrimary }}
                />
              </div>
            </div>

            <div style={{ display: 'flex', gap: 8, marginBottom: 10 }}>
              <div style={{ width: 96 }}>
                <div style={{ fontSize: 11, color: t.textMuted, marginBottom: 4 }}>人均（元）</div>
                <input
                  value={price}
                  onChange={(e) => setPrice(e.target.value)}
                  style={{ width: '100%', background: t.elevated, border: 'none', borderRadius: 9, padding: '8px 10px', fontFamily: V2_FONTS.mono, fontSize: 13, color: t.textPrimary }}
                />
              </div>
              <div style={{ flex: 1 }}>
                <div style={{ fontSize: 11, color: t.textMuted, marginBottom: 4 }}>一句话短评</div>
                <input
                  value={note}
                  onChange={(e) => setNote(e.target.value)}
                  placeholder="一句话真实感受…"
                  style={{ width: '100%', background: t.elevated, border: 'none', borderRadius: 9, padding: '8px 10px', fontSize: 12, color: t.textPrimary }}
                />
              </div>
            </div>

            <div style={{ background: t.elevated, borderRadius: 10, padding: '10px 12px', display: 'flex', justifyContent: 'space-between', alignItems: 'center', fontSize: 12, color: t.textSecondary }}>
              <span>添加菜品或门头照（最多 3 张）</span>
              <span style={{ color: t.primary, fontWeight: 700 }}>拍照 / 相册</span>
            </div>
          </div>
        </div>
      </div>
    </div>
  );
}

/* 屏 5：我的（共享集合协同 Wiki 管理 + 亮暗外观切换 + 味觉统计） */
function V2MineScreen({ mode, onChangeMode, t }) {
  const [copied, setCopied] = React.useState('');
  return (
    <div style={{ flex: 1, overflowY: 'auto', padding: '12px 16px 20px', background: t.canvas }}>
      <div style={{ display: 'flex', alignItems: 'center', gap: 12, marginBottom: 16 }}>
        <img src={t.icon} alt="味迹" style={{ width: 46, height: 46, borderRadius: 14, objectFit: 'contain', background: t.surface, border: `1px solid ${t.border}`, padding: 4 }} />
        <div>
          <div style={{ fontFamily: V2_FONTS.serif, fontSize: 20, fontWeight: 700, color: t.textPrimary }}>林小味</div>
          <div style={{ fontSize: 12, color: t.textSecondary, marginTop: 2 }}>已沉淀 28 家馆子 · 累计打卡 64 次</div>
        </div>
      </div>

      {/* 味觉概览三数 */}
      <div style={{ display: 'grid', gridTemplateColumns: 'repeat(3, 1fr)', gap: 8, marginBottom: 14 }}>
        {[
          { k: '必二刷', v: '18' },
          { k: '想吃清单', v: '7' },
          { k: '共享集合', v: '2' },
        ].map((item) => (
          <div key={item.k} style={{ background: t.surface, border: `1px solid ${t.border}`, borderRadius: 13, padding: '11px 10px', textAlign: 'center' }}>
            <div style={{ fontFamily: V2_FONTS.mono, fontSize: 20, fontWeight: 700, color: t.primary }}>{item.v}</div>
            <div style={{ fontSize: 11, color: t.textSecondary, marginTop: 3 }}>{item.k}</div>
          </div>
        ))}
      </div>

      {/* 亮暗外观切换（需求内置） */}
      <div style={{ background: t.surface, border: `1px solid ${t.border}`, borderRadius: 15, padding: 13, marginBottom: 13 }}>
        <div style={{ fontSize: 13, fontWeight: 700, color: t.textPrimary, marginBottom: 9 }}>外观主题（实时联动）</div>
        <div style={{ display: 'grid', gridTemplateColumns: 'repeat(3, 1fr)', gap: 6 }}>
          {[
            { id: 'light', label: '亮色模式' },
            { id: 'dark', label: '暗色模式' },
            { id: 'system', label: '跟随系统' },
          ].map((m) => {
            const act = mode === m.id;
            return (
              <button
                key={m.id}
                onClick={() => onChangeMode && onChangeMode(m.id === 'system' ? 'light' : m.id)}
                style={{
                  background: act ? t.tint : t.elevated,
                  color: act ? t.primary : t.textSecondary,
                  border: act ? `1px solid ${t.primary}` : '1px solid transparent',
                  borderRadius: 9,
                  padding: '8px 4px',
                  fontSize: 12,
                  fontWeight: act ? 700 : 500,
                  cursor: 'pointer',
                }}
              >{m.label}</button>
            );
          })}
        </div>
      </div>

      {/* 协同 Wiki 多集合管理 */}
      <div style={{ background: t.surface, border: `1px solid ${t.border}`, borderRadius: 15, padding: 13 }}>
        <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', marginBottom: 10 }}>
          <span style={{ fontSize: 13, fontWeight: 700, color: t.textPrimary }}>我的集合与协同 Wiki</span>
          <span style={{ fontSize: 12, color: t.primary, fontWeight: 700 }}>+ 新建集合</span>
        </div>
        <div style={{ display: 'flex', flexDirection: 'column', gap: 9 }}>
          {V2_COLLECTIONS.filter((c) => c.id !== '全部').map((c) => (
            <div key={c.id} style={{ background: t.elevated, borderRadius: 11, padding: '10px 12px' }}>
              <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', marginBottom: 4 }}>
                <span style={{ fontFamily: V2_FONTS.serif, fontSize: 14, fontWeight: 700, color: t.textPrimary }}>{c.name}</span>
                <span style={{ fontSize: 11, color: c.wiki ? t.primary : t.textMuted, fontWeight: 600 }}>
                  {c.wiki ? `${c.members.length}人协同 Wiki` : '个人私藏'}
                </span>
              </div>
              <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', fontSize: 11, color: t.textSecondary }}>
                <span>共 {c.count} 家店 · 成员：{c.members.join('、')}</span>
                {c.code && (
                  <button
                    onClick={() => setCopied(c.code)}
                    style={{ background: 'none', border: 'none', color: t.primary, fontSize: 11, fontWeight: 700, cursor: 'pointer', padding: 0 }}
                  >
                    {copied === c.code ? '已复制口令' : '邀请好友'}
                  </button>
                )}
              </div>
            </div>
          ))}
        </div>
      </div>
    </div>
  );
}

function V2Phone({ initial, mode, onChangeMode, t }) {
  const [tab, setTab] = React.useState(initial === 'detail' || initial === 'sheet' ? 'library' : initial);
  const [detailShop, setDetailShop] = React.useState(initial === 'detail' ? V2_INITIAL_SHOPS[0] : null);
  const [showSheet, setShowSheet] = React.useState(initial === 'sheet');
  const [shops, setShops] = React.useState(V2_INITIAL_SHOPS);

  const handleSaveNew = (newShop) => {
    setShops((prev) => [newShop, ...prev]);
  };

  const handleCheckin = (id) => {
    setShops((prev) => prev.map((s) => s.id === id ? { ...s, visits: s.visits + 1, daysAgo: 0, date: '今天', logs: [{ date: '今天', text: '再打卡 +1，记忆衰减刻度已重置。' }, ...s.logs] } : s));
    setDetailShop((prev) => prev && prev.id === id ? { ...prev, visits: prev.visits + 1, daysAgo: 0, date: '今天', logs: [{ date: '今天', text: '再打卡 +1，记忆衰减刻度已重置。' }, ...prev.logs] } : prev);
  };

  const handleConvertWish = (id) => {
    setShops((prev) => prev.map((s) => s.id === id ? { ...s, status: '必二刷', visits: 1, daysAgo: 0, date: '今天', logs: [{ date: '今天', text: '从想吃清单打卡转正为必二刷！' }] } : s));
    setDetailShop((prev) => prev && prev.id === id ? { ...prev, status: '必二刷', visits: 1, daysAgo: 0, date: '今天', logs: [{ date: '今天', text: '从想吃清单打卡转正为必二刷！' }] } : prev);
  };

  return (
    <IosFrame time="18:24" battery={88} darkMode={t.darkMode} screenBg={t.canvas}>
      <div style={{ position: 'relative', height: '100%', display: 'flex', flexDirection: 'column', fontFamily: V2_FONTS.sans, background: t.canvas }}>
        {detailShop ? (
          <V2DetailScreen
            shop={detailShop}
            t={t}
            onBack={() => setDetailShop(null)}
            onCheckin={handleCheckin}
            onConvertWish={handleConvertWish}
          />
        ) : (
          <>
            {tab === 'library' && <V2LibraryScreen shops={shops} t={t} onSelectShop={(s) => setDetailShop(s)} onGoDecide={() => setTab('decide')} />}
            {tab === 'decide' && <V2DecideScreen shops={shops} t={t} onSelectShop={(s) => setDetailShop(s)} />}
            {tab === 'mine' && <V2MineScreen mode={mode} onChangeMode={onChangeMode} t={t} />}
            <V2BottomNav activeTab={tab} onTab={setTab} onOpenLog={() => setShowSheet(true)} t={t} />
          </>
        )}
        {showSheet && <V2QuickLogSheet t={t} onClose={() => setShowSheet(false)} onSave={handleSaveNew} />}
      </div>
    </IosFrame>
  );
}

function PhoneTile({ label, note, scale = 0.8, node, t }) {
  const pw = 417, ph = 876;
  return (
    <div style={{ width: pw * scale }}>
      <div style={{ marginBottom: 10 }}>
        <div style={{ fontFamily: V2_FONTS.serif, fontSize: 16, fontWeight: 700, color: t.textPrimary, lineHeight: 1.3 }}>{label}</div>
        <div style={{ fontSize: 12, color: t.textSecondary, lineHeight: 1.45, marginTop: 3 }}>{note}</div>
      </div>
      <div style={{ width: pw * scale, height: ph * scale }}>
        <div style={{ transform: `scale(${scale})`, transformOrigin: '0 0', width: pw }}>{node}</div>
      </div>
    </div>
  );
}

function TasteTrailV2Board() {
  const initMode = new URLSearchParams(window.location.search).get('mode') === 'dark' ? 'dark' : 'light';
  const [mode, setMode] = React.useState(initMode);
  const t = window.TT_THEMES[mode];

  React.useEffect(() => {
    document.documentElement.style.background = t.boardBg;
    document.body.style.background = t.boardBg;
  }, [t.boardBg]);

  return (
    <div style={{ width: 1440, minHeight: 1860, background: t.boardBg, color: t.textPrimary, padding: '48px 56px 56px', fontFamily: V2_FONTS.sans }}>
      {/* 顶部标题区 + 右上角品牌切换卡 */}
      <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'flex-start', marginBottom: 38 }}>
        <div style={{ maxWidth: 820 }}>
          <div style={{ fontSize: 13, fontWeight: 700, color: t.primary, marginBottom: 10 }}>味迹 TasteTrail · 闭环产品架构正式版 v2</div>
          <div style={{ fontFamily: V2_FONTS.serif, fontSize: 52, fontWeight: 700, lineHeight: 1.08, color: t.textPrimary }}>私家味觉食谱</div>
          <div style={{ fontSize: 15, color: t.textSecondary, lineHeight: 1.65, marginTop: 14 }}>
            基于 6 项核心决策重构：底部 3 Tab（食迹 / 吃什么 / 我的）+ 全局「+ 记一家」渐进式 Bottom Sheet；四态状态机打通想吃清单与记忆库；协同 Wiki 多集合与四层渐进降级决策引擎。每台手机均可真实点击交互。
          </div>
        </div>

        <div style={{ width: 390, background: t.surface, border: `1px solid ${t.border}`, borderRadius: 16, padding: '16px 18px', boxShadow: t.shadow }}>
          <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', marginBottom: 10 }}>
            <img src={t.logo} alt="味迹 TasteTrail" style={{ height: 42, objectFit: 'contain', display: 'block' }} />
            <div style={{ display: 'flex', background: t.elevated, borderRadius: 999, padding: 3 }}>
              {[{ id: 'light', label: '亮色' }, { id: 'dark', label: '暗色' }].map((m) => (
                <button
                  key={m.id}
                  onClick={() => setMode(m.id)}
                  style={{
                    background: mode === m.id ? t.cta : 'transparent',
                    color: mode === m.id ? '#FFF' : t.textSecondary,
                    border: 'none',
                    borderRadius: 999,
                    padding: '5px 13px',
                    fontSize: 12,
                    fontWeight: 700,
                    cursor: 'pointer',
                  }}
                >{m.label}</button>
              ))}
            </div>
          </div>
          <div style={{ fontSize: 12, color: t.textSecondary, lineHeight: 1.5, marginBottom: 10 }}>
            全局与手机「我的」页均支持亮/暗双模式实时切换，严格遵循品牌 Token。
          </div>
          <div style={{ display: 'flex', gap: 7 }}>
            {[t.canvas, t.surface, t.elevated, t.primary, t.cta, t.textPrimary].map((c, i) => (
              <div key={i} style={{ width: 22, height: 22, borderRadius: 6, background: c, border: `1px solid ${t.border}` }} title={c} />
            ))}
          </div>
        </div>
      </div>

      {/* 第一排：主屏（放大 Hero）+ 吃什么 + 店铺防遗忘档案 */}
      <div style={{ display: 'flex', gap: 40, alignItems: 'flex-start', marginBottom: 46 }}>
        <PhoneTile
          label="Tab 1 · 食迹（记忆库主屏）"
          note="3 Tab + 全局「+ 记一家」；四态筛选（含想去）与高密度衰减列表卡"
          scale={0.94}
          t={t}
          node={<V2Phone initial="library" mode={mode} onChangeMode={setMode} t={t} />}
        />
        <div style={{ marginTop: 46 }}>
          <PhoneTile
            label="Tab 2 · 吃什么（四层决策引擎）"
            note="3 选 1 矩阵对比卡 + 盲盒抽签 + 右上可预览 Tier 4 零匹配兜底"
            scale={0.82}
            t={t}
            node={<V2Phone initial="decide" mode={mode} onChangeMode={setMode} t={t} />}
          />
        </div>
        <div style={{ marginTop: 92 }}>
          <PhoneTile
            label="二级详情 · 店铺防遗忘档案"
            note="Push 进入无 TabBar；+1 再打卡刷新衰减 + 红黑榜快速补菜 + 打卡流水"
            scale={0.82}
            t={t}
            node={<V2Phone initial="detail" mode={mode} onChangeMode={setMode} t={t} />}
          />
        </div>
      </div>

      {/* 第二排：全局 Bottom Sheet + 我的（集合与主题）+ 产品闭环架构说明卡 */}
      <div style={{ display: 'flex', gap: 40, alignItems: 'flex-start' }}>
        <PhoneTile
          label="全局动作 ·「+ 记一家」Bottom Sheet"
          note="上半区 3 项必填 3 秒即存，下半区免跳转选填红黑榜、短评与照片"
          scale={0.82}
          t={t}
          node={<V2Phone initial="sheet" mode={mode} onChangeMode={setMode} t={t} />}
        />
        <PhoneTile
          label="Tab 3 · 我的（集合协作与外观）"
          note="多集合协同 Wiki 邀请管理 + 亮/暗/跟随系统主题 + 个人味觉概览"
          scale={0.82}
          t={t}
          node={<V2Phone initial="mine" mode={mode} onChangeMode={setMode} t={t} />}
        />

        {/* 右下架构闭环总览卡 */}
        <div style={{ flex: 1, marginTop: 56, background: t.surface, border: `1px solid ${t.border}`, borderRadius: 20, padding: '26px 28px', boxShadow: t.shadow }}>
          <div style={{ fontSize: 12, fontWeight: 700, color: t.primary, marginBottom: 8 }}>产品闭环架构 · 6 项核心决策落地</div>
          <div style={{ fontFamily: V2_FONTS.serif, fontSize: 22, fontWeight: 700, color: t.textPrimary, marginBottom: 16 }}>
            从 3 秒记店到饭点召回的完整链路
          </div>
          <div style={{ display: 'flex', flexDirection: 'column', gap: 13 }}>
            {[
              { title: '1. 清晰 3-Tab + 全局录入', desc: '底部「食迹 / 吃什么 / 我的」+ 居中「+ 记一家」拉起 Bottom Sheet；详情页回归 Push 二级页。' },
              { title: '2. 店铺四态状态机', desc: '想去（Wishlist）→ 吃后一键「打卡转正」→ 必二刷 / 顺路 / 已拔草，彻底打通想吃与已吃。' },
              { title: '3. 协同 Wiki 多集合', desc: '共享集合内成员共同维护唯一红黑榜与短评，以最新编辑为准并轻量标注更新人。' },
              { title: '4. 档案置顶 + 轻量流水', desc: '详情页一键「+1 再打卡」刷新距上次天数、重置记忆衰减刻度，并沉淀日期流水。' },
              { title: '5. 四层渐进降级决策', desc: '必二刷强召回 → 弹性放宽 → 想去清单补充 → 0 匹配跳转高德/点评探店并引导回流记店。' },
            ].map((it) => (
              <div key={it.title} style={{ background: t.canvas, borderRadius: 12, padding: '11px 14px' }}>
                <div style={{ fontSize: 13, fontWeight: 700, color: t.textPrimary, marginBottom: 3 }}>{it.title}</div>
                <div style={{ fontSize: 12, color: t.textSecondary, lineHeight: 1.55 }}>{it.desc}</div>
              </div>
            ))}
          </div>
        </div>
      </div>

      <div style={{ marginTop: 42, fontSize: 12, color: t.textMuted }}>
        味迹 TasteTrail · 闭环架构正式版 v2 · 严格遵循用户 Light / Dark 双模式语义 Token 与真实品牌标识
      </div>
    </div>
  );
}

const root = ReactDOM.createRoot(document.getElementById('root'));
root.render(<TasteTrailV2Board />);
