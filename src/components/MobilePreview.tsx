import { useState } from 'react';
import {
  Activity,
  Bluetooth,
  Compass,
  Heart,
  Home,
  Moon,
  Sparkles,
  User,
  Watch,
} from 'lucide-react';

type MobileTab = 'home' | 'activity' | 'devices' | 'insights' | 'profile';

export function MobilePreview() {
  const [activeTab, setActiveTab] = useState<MobileTab>('home');

  const tabs: { id: MobileTab; label: string; icon: typeof Home }[] = [
    { id: 'home', label: 'Home', icon: Home },
    { id: 'activity', label: 'Activity', icon: Activity },
    { id: 'devices', label: 'Devices', icon: Watch },
    { id: 'insights', label: 'Insights', icon: Sparkles },
    { id: 'profile', label: 'Profile', icon: User },
  ];

  return (
    <div className="mx-auto w-full max-w-[340px] rounded-[28px] border border-[#E4E7F0] dark:border-[#2B2D3C] bg-[#F7F8FC] dark:bg-[#12131A] p-3 transition-colors">
      {/* Device Top Notch Bar */}
      <div className="flex items-center justify-between px-3 pt-1 pb-2 text-[11px] font-medium text-[#73778A] dark:text-[#9CA1B8] tabular-nums">
        <span>9:41</span>
        <span>Material 3 Preview · Demo Data</span>
      </div>

      {/* Screen Viewport */}
      <div className="min-h-[430px] rounded-[20px] border border-[#E4E7F0] dark:border-[#2B2D3C] bg-[#FFFFFF] dark:bg-[#1C1D27] p-4 flex flex-col justify-between transition-colors">
        {activeTab === 'home' && (
          <div className="space-y-4">
            <div className="flex items-start justify-between gap-2">
              <div>
                <p className="text-xs text-[#73778A] dark:text-[#9CA1B8]">
                  Demo Preview · Not Live Telemetry
                </p>
                <h4 className="text-base font-bold text-[#171923] dark:text-[#F3F4F8] mt-0.5">
                  Good morning, Alex
                </h4>
              </div>
              <div className="text-right text-[11px] font-medium text-[#14B8A6] dark:text-[#2DD4BF]">
                Watch Pro · 84%
              </div>
            </div>

            {/* Steps Progress Card */}
            <div className="rounded-2xl border border-[#E4E7F0] dark:border-[#2B2D3C] bg-[#F7F8FC] dark:bg-[#12131A] p-3.5">
              <div className="flex items-baseline justify-between">
                <span className="text-xs font-medium text-[#73778A] dark:text-[#9CA1B8]">
                  Daily Steps
                </span>
                <span className="text-xs font-mono text-[#635BFF] dark:text-[#7A73FF] tabular-nums">
                  74% of 10,000
                </span>
              </div>
              <p className="mt-1 text-2xl font-bold font-mono text-[#171923] dark:text-[#F3F4F8] tabular-nums">
                7,420
              </p>
              <div className="mt-2.5 h-2 w-full rounded-full bg-[#E4E7F0] dark:bg-[#2B2D3C] overflow-hidden">
                <div className="h-full w-[74%] rounded-full bg-[#635BFF] dark:bg-[#7A73FF]" />
              </div>
              <p className="mt-2 text-[11px] text-[#73778A] dark:text-[#9CA1B8]">
                Source: Health Connect (Demo Sample)
              </p>
            </div>

            {/* Secondary Metrics Row */}
            <div className="grid grid-cols-2 gap-2.5">
              <div className="rounded-xl border border-[#E4E7F0] dark:border-[#2B2D3C] p-3">
                <div className="flex items-center gap-1.5 text-xs text-[#73778A] dark:text-[#9CA1B8]">
                  <Heart className="w-3.5 h-3.5 text-[#F59E0B]" />
                  <span>Resting HR</span>
                </div>
                <p className="mt-1 text-lg font-bold font-mono text-[#171923] dark:text-[#F3F4F8] tabular-nums">
                  64 bpm
                </p>
              </div>
              <div className="rounded-xl border border-[#E4E7F0] dark:border-[#2B2D3C] p-3">
                <div className="flex items-center gap-1.5 text-xs text-[#73778A] dark:text-[#9CA1B8]">
                  <Moon className="w-3.5 h-3.5 text-[#14B8A6]" />
                  <span>Sleep</span>
                </div>
                <p className="mt-1 text-lg font-bold font-mono text-[#171923] dark:text-[#F3F4F8] tabular-nums">
                  7h 18m
                </p>
              </div>
            </div>

            {/* Weekly Bar Snapshot */}
            <div>
              <div className="flex items-center justify-between text-xs text-[#73778A] dark:text-[#9CA1B8] mb-2">
                <span>Weekly Steps Trend</span>
                <span className="font-mono tabular-nums">Avg 8,140</span>
              </div>
              <div className="grid grid-cols-7 gap-1.5 items-end h-14 pt-2">
                {[58, 72, 90, 64, 84, 95, 74].map((pct, idx) => (
                  <div key={idx} className="flex flex-col items-center gap-1 h-full justify-end">
                    <div
                      style={{ height: `${pct}%` }}
                      className={`w-full rounded-t ${
                        idx === 6
                          ? 'bg-[#635BFF] dark:bg-[#7A73FF]'
                          : 'bg-[#E4E7F0] dark:bg-[#2B2D3C]'
                      }`}
                    />
                  </div>
                ))}
              </div>
            </div>
          </div>
        )}

        {activeTab === 'activity' && (
          <div className="space-y-3">
            <div>
              <p className="text-xs text-[#73778A] dark:text-[#9CA1B8]">
                Activity Tracking · Demo Data
              </p>
              <h4 className="text-base font-bold text-[#171923] dark:text-[#F3F4F8] mt-0.5">
                Daily &amp; Workout Records
              </h4>
            </div>
            {[
              { title: 'Morning Walk', meta: '38 min · 3.1 km · Health Connect', steps: '4,120 steps' },
              { title: 'Evening Mobility', meta: '22 min · Manual Entry', steps: '1,050 steps' },
              { title: 'Commute Steps', meta: '29 min · 1.8 km · BLE GATT', steps: '2,250 steps' },
            ].map((item) => (
              <div
                key={item.title}
                className="rounded-xl border border-[#E4E7F0] dark:border-[#2B2D3C] p-3 flex items-center justify-between gap-2"
              >
                <div className="min-w-0">
                  <p className="text-sm font-semibold text-[#171923] dark:text-[#F3F4F8] truncate">
                    {item.title}
                  </p>
                  <p className="text-[11px] text-[#73778A] dark:text-[#9CA1B8] truncate">
                    {item.meta}
                  </p>
                </div>
                <span className="text-xs font-mono font-semibold text-[#635BFF] dark:text-[#7A73FF] whitespace-nowrap shrink-0 tabular-nums">
                  {item.steps}
                </span>
              </div>
            ))}
          </div>
        )}

        {activeTab === 'devices' && (
          <div className="space-y-3">
            <div>
              <p className="text-xs text-[#73778A] dark:text-[#9CA1B8]">
                Wearable Registry · Demo Preview
              </p>
              <h4 className="text-base font-bold text-[#171923] dark:text-[#F3F4F8] mt-0.5">
                Connected Devices
              </h4>
            </div>
            <div className="rounded-xl border border-[#E4E7F0] dark:border-[#2B2D3C] p-3.5 space-y-2">
              <div className="flex items-center justify-between">
                <span className="text-sm font-semibold text-[#171923] dark:text-[#F3F4F8]">
                  PulseBand BLE-04
                </span>
                <span className="text-xs font-medium text-[#14B8A6] dark:text-[#2DD4BF]">
                  Connected
                </span>
              </div>
              <p className="text-xs text-[#73778A] dark:text-[#9CA1B8]">
                Protocol: BLE GATT (0x180D, 0x180F) · Synced 4m ago
              </p>
            </div>
            <div className="rounded-xl border border-[#E4E7F0] dark:border-[#2B2D3C] p-3.5 space-y-1.5">
              <div className="flex items-center justify-between">
                <span className="text-sm font-semibold text-[#171923] dark:text-[#F3F4F8]">
                  Legacy Band X1
                </span>
                <span className="text-xs font-medium text-[#F59E0B] dark:text-[#FBBF24]">
                  Unsupported
                </span>
              </div>
              <p className="text-xs text-[#73778A] dark:text-[#9CA1B8]">
                Proprietary protocol not supported; use Health Connect if bridged.
              </p>
            </div>
            <div className="pt-1 flex items-center gap-2 text-xs text-[#635BFF] dark:text-[#7A73FF] font-medium">
              <Bluetooth className="w-3.5 h-3.5" />
              <span>Scan compatible GATT devices</span>
            </div>
          </div>
        )}

        {activeTab === 'insights' && (
          <div className="space-y-3">
            <div>
              <p className="text-xs text-[#73778A] dark:text-[#9CA1B8]">
                AI Insights · Informational Only
              </p>
              <h4 className="text-base font-bold text-[#171923] dark:text-[#F3F4F8] mt-0.5">
                Weekly Activity Summary
              </h4>
            </div>
            <div className="rounded-xl border border-[#E4E7F0] dark:border-[#2B2D3C] p-3.5 space-y-2">
              <p className="text-xs leading-relaxed text-[#171923] dark:text-[#F3F4F8]">
                Your recorded step count averaged 8,140 steps/day this week, 9% higher than last week across Health Connect and manual entries.
              </p>
              <p className="text-[11px] leading-relaxed text-[#73778A] dark:text-[#9CA1B8]">
                Disclaimer: General informational summary only. Not medical advice, diagnosis, or treatment.
              </p>
            </div>
            <div className="rounded-xl border border-[#E4E7F0] dark:border-[#2B2D3C] p-3 flex items-center justify-between text-xs text-[#73778A] dark:text-[#9CA1B8]">
              <span>Ask about your activity trends...</span>
              <Compass className="w-4 h-4 text-[#635BFF] dark:text-[#7A73FF]" />
            </div>
          </div>
        )}

        {activeTab === 'profile' && (
          <div className="space-y-3">
            <div>
              <p className="text-xs text-[#73778A] dark:text-[#9CA1B8]">
                Account &amp; Privacy
              </p>
              <h4 className="text-base font-bold text-[#171923] dark:text-[#F3F4F8] mt-0.5">
                Alex Morgan
              </h4>
            </div>
            {[
              { label: 'Data Sources & Consents', value: 'Health Connect' },
              { label: 'Daily Step Goal', value: '10,000' },
              { label: 'Timezone', value: 'America/Los_Angeles' },
              { label: 'Notifications', value: 'Enabled · 19:00' },
            ].map((row) => (
              <div
                key={row.label}
                className="flex items-center justify-between py-2 border-b border-[#E4E7F0] dark:border-[#2B2D3C] last:border-b-0 text-xs"
              >
                <span className="text-[#73778A] dark:text-[#9CA1B8]">{row.label}</span>
                <span className="font-medium text-[#171923] dark:text-[#F3F4F8]">{row.value}</span>
              </div>
            ))}
          </div>
        )}

        {/* Material 3 Bottom Navigation */}
        <nav
          aria-label="Mobile preview navigation"
          className="mt-4 pt-2.5 border-t border-[#E4E7F0] dark:border-[#2B2D3C] grid grid-cols-5 gap-1"
        >
          {tabs.map((tab) => {
            const Icon = tab.icon;
            const isActive = activeTab === tab.id;
            return (
              <button
                key={tab.id}
                type="button"
                onClick={() => setActiveTab(tab.id)}
                className={`flex flex-col items-center justify-center py-1.5 rounded-xl text-[10px] font-medium transition-colors cursor-pointer ${
                  isActive
                    ? 'bg-[#635BFF]/10 text-[#635BFF] dark:bg-[#7A73FF]/15 dark:text-[#7A73FF]'
                    : 'text-[#73778A] dark:text-[#9CA1B8] hover:text-[#171923] dark:hover:text-[#F3F4F8]'
                }`}
              >
                <Icon className="w-4 h-4 mb-0.5" />
                <span className="whitespace-nowrap">{tab.label}</span>
              </button>
            );
          })}
        </nav>
      </div>
    </div>
  );
}
