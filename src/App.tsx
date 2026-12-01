import { useEffect, useMemo, useState } from 'react';
import {
  CheckCircle2,
  Clock,
  Database,
  Layers,
  Moon,
  Palette,
  Search,
  ShieldCheck,
  Smartphone,
  Sun,
  Terminal,
} from 'lucide-react';
import {
  COLOR_TOKENS,
  DATA_PROVENANCE_TYPES,
  PHASES,
  SCHEMA_TABLES,
  TECH_STACK,
  type SchemaTable,
} from './data/phase1Data';
import { MobilePreview } from './components/MobilePreview';

type WorkspaceSection = 'architecture' | 'database' | 'design' | 'roadmap';
type StackFilter = 'All' | 'Flutter Mobile' | 'Express Backend' | 'Database & AI';
type DomainFilter = 'All' | SchemaTable['domain'];

export default function App() {
  const [darkMode, setDarkMode] = useState(false);
  const [section, setSection] = useState<WorkspaceSection>('architecture');
  const [stackFilter, setStackFilter] = useState<StackFilter>('All');
  const [domainFilter, setDomainFilter] = useState<DomainFilter>('All');
  const [schemaSearch, setSchemaSearch] = useState('');
  const [selectedTableName, setSelectedTableName] = useState<string>(SCHEMA_TABLES[0].name);

  useEffect(() => {
    const root = document.documentElement;
    if (darkMode) {
      root.classList.add('dark');
    } else {
      root.classList.remove('dark');
    }
  }, [darkMode]);

  const filteredStack = useMemo(() => {
    if (stackFilter === 'All') return TECH_STACK;
    return TECH_STACK.filter((item) => item.target === stackFilter);
  }, [stackFilter]);

  const filteredTables = useMemo(() => {
    const query = schemaSearch.trim().toLowerCase();
    return SCHEMA_TABLES.filter((table) => {
      const matchesDomain = domainFilter === 'All' || table.domain === domainFilter;
      const matchesQuery =
        !query ||
        table.name.toLowerCase().includes(query) ||
        table.purpose.toLowerCase().includes(query) ||
        table.columns.some((c) => c.name.toLowerCase().includes(query));
      return matchesDomain && matchesQuery;
    });
  }, [domainFilter, schemaSearch]);

  const selectedTable = useMemo(() => {
    return (
      filteredTables.find((t) => t.name === selectedTableName) ||
      filteredTables[0] ||
      SCHEMA_TABLES[0]
    );
  }, [filteredTables, selectedTableName]);

  const navItems: { id: WorkspaceSection; label: string; icon: typeof Layers }[] = [
    { id: 'architecture', label: 'Architecture & Stack', icon: Layers },
    { id: 'database', label: 'MySQL Schema (19)', icon: Database },
    { id: 'design', label: 'UI/UX Design System', icon: Palette },
    { id: 'roadmap', label: '25-Phase Roadmap', icon: Clock },
  ];

  const sectionBreadcrumbs: Record<WorkspaceSection, string> = {
    architecture: 'WearSync / Phase 1 / Architecture & Stack',
    database: 'WearSync / Phase 1 / MySQL & Prisma Schema',
    design: 'WearSync / Phase 1 / Material 3 Design System',
    roadmap: 'WearSync / Phase 1 / Incremental Build Plan',
  };

  return (
    <div className="min-h-screen bg-[#F7F8FC] dark:bg-[#12131A] text-[#171923] dark:text-[#F3F4F8] transition-colors flex flex-col lg:flex-row">
      {/* Left Workspace Sidebar */}
      <aside className="w-full lg:w-[264px] lg:shrink-0 border-b lg:border-b-0 lg:border-r border-[#E4E7F0] dark:border-[#2B2D3C] bg-[#FFFFFF] dark:bg-[#1C1D27] p-5 flex flex-col justify-between">
        <div>
          <div className="flex items-center justify-between lg:block">
            <span className="font-display text-lg font-bold tracking-tight text-[#171923] dark:text-[#F3F4F8] whitespace-nowrap">
              WearSync
            </span>
            <p className="hidden lg:block mt-1 text-xs text-[#73778A] dark:text-[#9CA1B8]">
              Smart Wearable Companion · Phase 25
            </p>
          </div>

          <nav aria-label="Workspace sections" className="mt-5 flex lg:flex-col gap-1 overflow-x-auto">
            {navItems.map((item) => {
              const Icon = item.icon;
              const active = section === item.id;
              return (
                <button
                  key={item.id}
                  type="button"
                  onClick={() => setSection(item.id)}
                  className={`flex items-center gap-2.5 px-3 py-2.5 rounded-xl text-sm font-medium transition-colors whitespace-nowrap shrink-0 cursor-pointer text-left ${
                    active
                      ? 'bg-[#635BFF] text-white dark:bg-[#7A73FF] dark:text-[#12131A]'
                      : 'text-[#73778A] dark:text-[#9CA1B8] hover:bg-[#F7F8FC] dark:hover:bg-[#12131A] hover:text-[#171923] dark:hover:text-[#F3F4F8]'
                  }`}
                >
                  <Icon className="w-4 h-4 shrink-0" />
                  <span>{item.label}</span>
                </button>
              );
            })}
          </nav>
        </div>

        <div className="hidden lg:block pt-6 border-t border-[#E4E7F0] dark:border-[#2B2D3C] space-y-2 text-xs text-[#73778A] dark:text-[#9CA1B8]">
          <p className="font-medium text-[#171923] dark:text-[#F3F4F8]">Generated Artifacts</p>
          <p className="font-mono text-[11px] leading-relaxed">
            WearSync/documentation/
            <br />
            WearSync/mobile/
            <br />
            WearSync/backend/.env.example
          </p>
        </div>
      </aside>

      {/* Main Content Area */}
      <div className="flex-1 min-w-0 flex flex-col">
        {/* Top Bar */}
        <header className="border-b border-[#E4E7F0] dark:border-[#2B2D3C] bg-[#FFFFFF] dark:bg-[#1C1D27] px-6 py-4 flex items-center justify-between gap-6">
          <p className="text-xs sm:text-sm font-medium text-[#73778A] dark:text-[#9CA1B8] truncate">
            {sectionBreadcrumbs[section]}
          </p>
          <button
            type="button"
            onClick={() => setDarkMode((prev) => !prev)}
            className="inline-flex items-center gap-2 px-4 py-2 rounded-xl border border-[#E4E7F0] dark:border-[#2B2D3C] bg-[#F7F8FC] dark:bg-[#12131A] text-xs font-medium text-[#171923] dark:text-[#F3F4F8] hover:border-[#635BFF] dark:hover:border-[#7A73FF] transition-colors whitespace-nowrap shrink-0 cursor-pointer"
          >
            {darkMode ? <Sun className="w-3.5 h-3.5" /> : <Moon className="w-3.5 h-3.5" />}
            <span>{darkMode ? 'Light Mode' : 'Dark Mode'}</span>
          </button>
        </header>

        <main className="flex-1 p-6 lg:p-8 max-w-[1180px] w-full mx-auto space-y-8">
          {/* SECTION 1: ARCHITECTURE & STACK */}
          {section === 'architecture' && (
            <div className="space-y-8">
              <section className="flex flex-col md:flex-row md:items-end justify-between gap-4">
                <div>
                  <p className="text-xs font-medium text-[#635BFF] dark:text-[#7A73FF]">
                    Phase 1 Deliverable · Architecture &amp; Technical Stack
                  </p>
                  <h1 className="mt-1 text-2xl sm:text-3xl font-bold tracking-tight text-[#171923] dark:text-[#F3F4F8] max-w-2xl">
                    Decoupled Flutter Companion, Express API, and Normalized MySQL Store
                  </h1>
                </div>
                <div className="text-xs text-[#73778A] dark:text-[#9CA1B8] tabular-nums">
                  19 MySQL Tables · 5 Bottom Nav Tabs · 25 Planned Phases
                </div>
              </section>

              {/* 4-Layer Architecture Grid */}
              <section className="grid grid-cols-1 md:grid-cols-2 xl:grid-cols-4 gap-4">
                {[
                  {
                    icon: Smartphone,
                    title: 'Flutter Mobile Client',
                    summary: 'Material 3 UI, Riverpod state, GoRouter navigation, Dio refresh-token interceptor, and local offline sync queue.',
                  },
                  {
                    icon: ShieldCheck,
                    title: 'Express TypeScript API',
                    summary: 'REST controllers with Zod validation, JWT + bcrypt auth, Helmet, CORS, rate limiting, and strict req.user ownership checks.',
                  },
                  {
                    icon: Database,
                    title: 'MySQL + Prisma ORM',
                    summary: '19 relational tables with UTC DATETIME(3) timestamps, external_record_id deduplication, and soft deletion.',
                  },
                  {
                    icon: Terminal,
                    title: 'Wearable & AI Adapters',
                    summary: 'Pluggable BLE GATT, Health Connect, HealthKit, and Manual providers plus server-side Gemini informational insights.',
                  },
                ].map((block) => {
                  const Icon = block.icon;
                  return (
                    <div
                      key={block.title}
                      className="rounded-2xl border border-[#E4E7F0] dark:border-[#2B2D3C] bg-[#FFFFFF] dark:bg-[#1C1D27] p-5 space-y-2.5"
                    >
                      <Icon className="w-5 h-5 text-[#635BFF] dark:text-[#7A73FF]" />
                      <h2 className="text-base font-bold text-[#171923] dark:text-[#F3F4F8]">
                        {block.title}
                      </h2>
                      <p className="text-sm leading-relaxed text-[#73778A] dark:text-[#9CA1B8]">
                        {block.summary}
                      </p>
                    </div>
                  );
                })}
              </section>

              {/* Technical Stack Selection Table */}
              <section className="rounded-2xl border border-[#E4E7F0] dark:border-[#2B2D3C] bg-[#FFFFFF] dark:bg-[#1C1D27] p-6 space-y-4">
                <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-3">
                  <div>
                    <h2 className="text-lg font-bold text-[#171923] dark:text-[#F3F4F8]">
                      Technical Stack Selection
                    </h2>
                    <p className="text-xs text-[#73778A] dark:text-[#9CA1B8]">
                      Verified target dependencies for Phase 2 (Flutter) and Phase 6 (Backend)
                    </p>
                  </div>
                  <div className="flex items-center gap-1 p-1 rounded-xl bg-[#F7F8FC] dark:bg-[#12131A] border border-[#E4E7F0] dark:border-[#2B2D3C] overflow-x-auto">
                    {(['All', 'Flutter Mobile', 'Express Backend', 'Database & AI'] as StackFilter[]).map((filter) => (
                      <button
                        key={filter}
                        type="button"
                        onClick={() => setStackFilter(filter)}
                        className={`px-3 py-1.5 rounded-lg text-xs font-medium transition-colors whitespace-nowrap shrink-0 cursor-pointer ${
                          stackFilter === filter
                            ? 'bg-[#FFFFFF] dark:bg-[#1C1D27] text-[#171923] dark:text-[#F3F4F8] shadow-xs'
                            : 'text-[#73778A] dark:text-[#9CA1B8] hover:text-[#171923] dark:hover:text-[#F3F4F8]'
                        }`}
                      >
                        {filter}
                      </button>
                    ))}
                  </div>
                </div>

                <div className="overflow-x-auto">
                  <table className="w-full text-left border-collapse">
                    <thead>
                      <tr className="border-b border-[#E4E7F0] dark:border-[#2B2D3C] text-xs font-semibold text-[#73778A] dark:text-[#9CA1B8]">
                        <th className="py-3 pr-4">Layer</th>
                        <th className="py-3 pr-4">Technology</th>
                        <th className="py-3 pr-4">Target</th>
                        <th className="py-3">Architectural Role</th>
                      </tr>
                    </thead>
                    <tbody className="divide-y divide-[#E4E7F0] dark:divide-[#2B2D3C] text-sm">
                      {filteredStack.map((item) => (
                        <tr key={item.layer} className="hover:bg-[#F7F8FC]/60 dark:hover:bg-[#12131A]/40">
                          <td className="py-3 pr-4 font-medium text-[#171923] dark:text-[#F3F4F8] whitespace-nowrap">
                            {item.layer}
                          </td>
                          <td className="py-3 pr-4 font-mono text-xs text-[#635BFF] dark:text-[#7A73FF] whitespace-nowrap">
                            {item.technology}
                          </td>
                          <td className="py-3 pr-4 text-xs text-[#73778A] dark:text-[#9CA1B8] whitespace-nowrap">
                            {item.target}
                          </td>
                          <td className="py-3 text-[#73778A] dark:text-[#9CA1B8]">
                            {item.purpose}
                          </td>
                        </tr>
                      ))}
                    </tbody>
                  </table>
                </div>
              </section>

              {/* Wearable Data Provenance Rules */}
              <section className="rounded-2xl border border-[#E4E7F0] dark:border-[#2B2D3C] bg-[#FFFFFF] dark:bg-[#1C1D27] p-6 space-y-4">
                <div>
                  <h2 className="text-lg font-bold text-[#171923] dark:text-[#F3F4F8]">
                    Wearable Integration &amp; Data Provenance Boundaries
                  </h2>
                  <p className="text-xs text-[#73778A] dark:text-[#9CA1B8]">
                    Every synced or entered measurement carries a strict data_source tag; unavailable hardware is never fabricated.
                  </p>
                </div>
                <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-3 gap-4">
                  {DATA_PROVENANCE_TYPES.map((source) => (
                    <div
                      key={source.code}
                      className="rounded-xl border border-[#E4E7F0] dark:border-[#2B2D3C] p-4 space-y-1.5"
                    >
                      <div className="flex items-center justify-between gap-2">
                        <span className="text-sm font-bold text-[#171923] dark:text-[#F3F4F8]">
                          {source.label}
                        </span>
                        <span className="font-mono text-[11px] text-[#14B8A6] dark:text-[#2DD4BF]">
                          {source.code}
                        </span>
                      </div>
                      <p className="text-xs leading-relaxed text-[#73778A] dark:text-[#9CA1B8]">
                        {source.detail}
                      </p>
                    </div>
                  ))}
                </div>
              </section>
            </div>
          )}

          {/* SECTION 2: DATABASE SCHEMA EXPLORER */}
          {section === 'database' && (
            <div className="space-y-6">
              <div>
                <p className="text-xs font-medium text-[#635BFF] dark:text-[#7A73FF]">
                  Phase 1 Deliverable · Normalized Relational Design
                </p>
                <h1 className="mt-1 text-2xl sm:text-3xl font-bold tracking-tight text-[#171923] dark:text-[#F3F4F8]">
                  19 MySQL Tables for Prisma ORM
                </h1>
                <p className="mt-1 text-sm text-[#73778A] dark:text-[#9CA1B8]">
                  UTC DATETIME(3) timestamps · IANA timezone daily bucketing · External ID deduplication · Soft deletion
                </p>
              </div>

              {/* Filter + Search Controls */}
              <div className="flex flex-col md:flex-row md:items-center justify-between gap-3">
                <div className="flex items-center gap-1 p-1 rounded-xl bg-[#FFFFFF] dark:bg-[#1C1D27] border border-[#E4E7F0] dark:border-[#2B2D3C] overflow-x-auto">
                  {(['All', 'Identity', 'Devices', 'Activity & Health', 'Notifications', 'AI Insights'] as DomainFilter[]).map((domain) => (
                    <button
                      key={domain}
                      type="button"
                      onClick={() => setDomainFilter(domain)}
                      className={`px-3 py-1.5 rounded-lg text-xs font-medium transition-colors whitespace-nowrap shrink-0 cursor-pointer ${
                        domainFilter === domain
                          ? 'bg-[#635BFF] text-white dark:bg-[#7A73FF] dark:text-[#12131A]'
                          : 'text-[#73778A] dark:text-[#9CA1B8] hover:text-[#171923] dark:hover:text-[#F3F4F8]'
                      }`}
                    >
                      {domain}
                    </button>
                  ))}
                </div>

                <div className="relative w-full md:w-64">
                  <Search className="w-4 h-4 text-[#73778A] dark:text-[#9CA1B8] absolute left-3 top-1/2 -translate-y-1/2" />
                  <input
                    type="text"
                    value={schemaSearch}
                    onChange={(e) => setSchemaSearch(e.target.value)}
                    placeholder="Filter tables or columns..."
                    className="w-full pl-9 pr-3 py-2 rounded-xl border border-[#E4E7F0] dark:border-[#2B2D3C] bg-[#FFFFFF] dark:bg-[#1C1D27] text-sm text-[#171923] dark:text-[#F3F4F8] placeholder:text-[#73778A] focus:outline-none focus:border-[#635BFF]"
                  />
                </div>
              </div>

              {filteredTables.length === 0 ? (
                <div className="rounded-2xl border border-[#E4E7F0] dark:border-[#2B2D3C] bg-[#FFFFFF] dark:bg-[#1C1D27] p-8 text-center space-y-2">
                  <p className="text-sm font-semibold text-[#171923] dark:text-[#F3F4F8]">
                    No tables match &ldquo;{schemaSearch}&rdquo;
                  </p>
                  <button
                    type="button"
                    onClick={() => {
                      setSchemaSearch('');
                      setDomainFilter('All');
                    }}
                    className="px-4 py-2 rounded-xl bg-[#635BFF] text-white text-xs font-medium cursor-pointer"
                  >
                    Reset Filter
                  </button>
                </div>
              ) : (
                <div className="grid grid-cols-1 lg:grid-cols-12 gap-6 items-start">
                  {/* Table List */}
                  <div className="lg:col-span-5 rounded-2xl border border-[#E4E7F0] dark:border-[#2B2D3C] bg-[#FFFFFF] dark:bg-[#1C1D27] divide-y divide-[#E4E7F0] dark:divide-[#2B2D3C] overflow-hidden">
                    {filteredTables.map((table) => {
                      const isSelected = selectedTable.name === table.name;
                      return (
                        <button
                          key={table.name}
                          type="button"
                          onClick={() => setSelectedTableName(table.name)}
                          className={`w-full text-left px-4 py-3 flex items-center justify-between gap-3 transition-colors cursor-pointer ${
                            isSelected
                              ? 'bg-[#635BFF]/8 dark:bg-[#7A73FF]/15'
                              : 'hover:bg-[#F7F8FC] dark:hover:bg-[#12131A]/50'
                          }`}
                        >
                          <div className="min-w-0">
                            <p className="font-mono text-sm font-semibold text-[#171923] dark:text-[#F3F4F8] truncate">
                              {table.name}
                            </p>
                            <p className="text-xs text-[#73778A] dark:text-[#9CA1B8] truncate">
                              {table.domain} · {table.columns.length} columns
                            </p>
                          </div>
                          <span className="font-mono text-xs text-[#635BFF] dark:text-[#7A73FF] shrink-0 tabular-nums">
                            Inspect
                          </span>
                        </button>
                      );
                    })}
                  </div>

                  {/* Selected Table Inspector */}
                  <div className="lg:col-span-7 rounded-2xl border border-[#E4E7F0] dark:border-[#2B2D3C] bg-[#FFFFFF] dark:bg-[#1C1D27] p-6 space-y-4">
                    <div>
                      <div className="flex items-center justify-between gap-2">
                        <h2 className="font-mono text-xl font-bold text-[#171923] dark:text-[#F3F4F8]">
                          {selectedTable.name}
                        </h2>
                        <span className="text-xs font-medium text-[#635BFF] dark:text-[#7A73FF]">
                          {selectedTable.domain}
                        </span>
                      </div>
                      <p className="mt-1 text-sm text-[#73778A] dark:text-[#9CA1B8]">
                        {selectedTable.purpose}
                      </p>
                    </div>

                    <div className="text-xs text-[#73778A] dark:text-[#9CA1B8]">
                      <span className="font-semibold text-[#171923] dark:text-[#F3F4F8]">
                        Indexes &amp; Constraints:{' '}
                      </span>
                      <span className="font-mono">{selectedTable.indexes.join(' · ')}</span>
                    </div>

                    <div className="overflow-x-auto">
                      <table className="w-full text-left border-collapse">
                        <thead>
                          <tr className="border-b border-[#E4E7F0] dark:border-[#2B2D3C] text-xs font-semibold text-[#73778A] dark:text-[#9CA1B8]">
                            <th className="py-2.5 pr-3">Column</th>
                            <th className="py-2.5 pr-3">MySQL Type</th>
                            <th className="py-2.5">Key / Constraint</th>
                          </tr>
                        </thead>
                        <tbody className="divide-y divide-[#E4E7F0] dark:divide-[#2B2D3C] text-xs">
                          {selectedTable.columns.map((col) => (
                            <tr key={col.name}>
                              <td className="py-2.5 pr-3 font-mono font-semibold text-[#171923] dark:text-[#F3F4F8]">
                                {col.name}
                              </td>
                              <td className="py-2.5 pr-3 font-mono text-[#635BFF] dark:text-[#7A73FF]">
                                {col.type}
                              </td>
                              <td className="py-2.5 font-mono text-[#73778A] dark:text-[#9CA1B8]">
                                {col.constraint}
                              </td>
                            </tr>
                          ))}
                        </tbody>
                      </table>
                    </div>
                  </div>
                </div>
              )}
            </div>
          )}

          {/* SECTION 3: UI/UX DESIGN SYSTEM & MOBILE PREVIEW */}
          {section === 'design' && (
            <div className="grid grid-cols-1 xl:grid-cols-12 gap-8 items-start">
              <div className="xl:col-span-7 space-y-6">
                <div>
                  <p className="text-xs font-medium text-[#635BFF] dark:text-[#7A73FF]">
                    Phase 1 Deliverable · Material 3 Tokens
                  </p>
                  <h1 className="mt-1 text-2xl sm:text-3xl font-bold tracking-tight text-[#171923] dark:text-[#F3F4F8]">
                    Light &amp; Dark Theme System
                  </h1>
                  <p className="mt-1 text-sm text-[#73778A] dark:text-[#9CA1B8]">
                    Toggle the top-right theme button to inspect both Light and Dark Material 3 surfaces simultaneously across tokens and the interactive mobile shell.
                  </p>
                </div>

                {/* Color Palette Grid */}
                <div className="rounded-2xl border border-[#E4E7F0] dark:border-[#2B2D3C] bg-[#FFFFFF] dark:bg-[#1C1D27] p-5 space-y-3">
                  <h2 className="text-base font-bold text-[#171923] dark:text-[#F3F4F8]">
                    Color Tokens
                  </h2>
                  <div className="divide-y divide-[#E4E7F0] dark:divide-[#2B2D3C]">
                    {COLOR_TOKENS.map((token) => (
                      <div key={token.name} className="py-3 flex items-center justify-between gap-4">
                        <div className="flex items-center gap-3 min-w-0">
                          <div
                            style={{ backgroundColor: darkMode ? token.dark : token.light }}
                            className="w-8 h-8 rounded-lg border border-[#E4E7F0] dark:border-[#2B2D3C] shrink-0"
                          />
                          <div className="min-w-0">
                            <p className="text-sm font-semibold text-[#171923] dark:text-[#F3F4F8]">
                              {token.name}
                            </p>
                            <p className="text-xs text-[#73778A] dark:text-[#9CA1B8] truncate">
                              {token.usage}
                            </p>
                          </div>
                        </div>
                        <div className="text-right font-mono text-xs text-[#73778A] dark:text-[#9CA1B8] shrink-0 tabular-nums">
                          <span>{token.light}</span>
                          <span className="mx-1.5">/</span>
                          <span>{token.dark}</span>
                        </div>
                      </div>
                    ))}
                  </div>
                </div>

                {/* Typography & Spacing Tokens */}
                <div className="rounded-2xl border border-[#E4E7F0] dark:border-[#2B2D3C] bg-[#FFFFFF] dark:bg-[#1C1D27] p-5 space-y-3">
                  <h2 className="text-base font-bold text-[#171923] dark:text-[#F3F4F8]">
                    Typography &amp; Layout Math
                  </h2>
                  <div className="grid grid-cols-1 sm:grid-cols-3 gap-4 pt-1">
                    <div className="space-y-1">
                      <p className="text-xs text-[#73778A] dark:text-[#9CA1B8]">Display</p>
                      <p className="font-display text-lg font-bold text-[#171923] dark:text-[#F3F4F8]">
                        Plus Jakarta Sans
                      </p>
                    </div>
                    <div className="space-y-1">
                      <p className="text-xs text-[#73778A] dark:text-[#9CA1B8]">Body</p>
                      <p className="text-lg font-medium text-[#171923] dark:text-[#F3F4F8]">
                        DM Sans
                      </p>
                    </div>
                    <div className="space-y-1">
                      <p className="text-xs text-[#73778A] dark:text-[#9CA1B8]">Metrics</p>
                      <p className="font-mono text-lg font-semibold text-[#635BFF] dark:text-[#7A73FF] tabular-nums">
                        7,420 steps
                      </p>
                    </div>
                  </div>
                </div>
              </div>

              {/* Interactive 5-Tab Flutter Preview */}
              <div className="xl:col-span-5 space-y-3">
                <p className="text-xs font-medium text-center text-[#73778A] dark:text-[#9CA1B8]">
                  Interactive 5-Tab Bottom Navigation Blueprint (Click tabs below)
                </p>
                <MobilePreview />
              </div>
            </div>
          )}

          {/* SECTION 4: 25-PHASE ROADMAP & SETUP */}
          {section === 'roadmap' && (
            <div className="space-y-6">
              <div>
                <p className="text-xs font-medium text-[#635BFF] dark:text-[#7A73FF]">
                  Incremental Delivery Plan · Phases 1–25
                </p>
                <h1 className="mt-1 text-2xl sm:text-3xl font-bold tracking-tight text-[#171923] dark:text-[#F3F4F8]">
                  WearSync Implementation Roadmap
                </h1>
                <p className="mt-1 text-sm text-[#73778A] dark:text-[#9CA1B8]">
                  Phase 1 documentation and blueprint files are created in WearSync/. Phases 2–25 remain queued until executed sequentially.
                </p>
              </div>

              <div className="rounded-2xl border border-[#E4E7F0] dark:border-[#2B2D3C] bg-[#FFFFFF] dark:bg-[#1C1D27] divide-y divide-[#E4E7F0] dark:divide-[#2B2D3C]">
                {PHASES.map((item) => (
                  <div
                    key={item.phase}
                    className="px-5 py-3.5 flex flex-col sm:flex-row sm:items-center justify-between gap-2"
                  >
                    <div className="flex items-start gap-3">
                      <span className="font-mono text-xs font-semibold text-[#635BFF] dark:text-[#7A73FF] pt-0.5 tabular-nums w-16 shrink-0">
                        Phase {String(item.phase).padStart(2, '0')}
                      </span>
                      <div>
                        <p className="text-sm font-semibold text-[#171923] dark:text-[#F3F4F8]">
                          {item.title}
                        </p>
                        <p className="text-xs text-[#73778A] dark:text-[#9CA1B8]">
                          {item.scope}
                        </p>
                      </div>
                    </div>
                    <div className="flex items-center gap-1.5 text-xs font-medium shrink-0 sm:pl-4">
                      {item.status === 'completed' ? (
                        <>
                          <CheckCircle2 className="w-4 h-4 text-[#14B8A6]" />
                          <span className="text-[#14B8A6] dark:text-[#2DD4BF]">Completed</span>
                        </>
                      ) : (
                        <span className="text-[#73778A] dark:text-[#9CA1B8]">Queued</span>
                      )}
                    </div>
                  </div>
                ))}
              </div>
            </div>
          )}
        </main>
      </div>
    </div>
  );
}
