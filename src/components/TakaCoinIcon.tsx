import { useId } from "react";

/** Golden ৳ coin — used for the "সঞ্চয়" tab of the personal / family type. */
export function TakaCoinIcon({ className, size = 22 }: { className?: string; size?: number }) {
  const uid = useId().replace(/:/g, "");
  return (
    <svg
      viewBox="0 0 24 24"
      width={size}
      height={size}
      aria-hidden="true"
      className={className}
      style={{ filter: "drop-shadow(0 1px 2px rgba(0,0,0,0.35))" }}
    >
      <defs>
        <linearGradient id={`${uid}-g`} x1="4" y1="3" x2="20" y2="21" gradientUnits="userSpaceOnUse">
          <stop offset="0" stopColor="#FFE680" />
          <stop offset="0.5" stopColor="#FFC107" />
          <stop offset="1" stopColor="#B8860B" />
        </linearGradient>
      </defs>
      <circle cx="12" cy="12" r="10.5" fill={`url(#${uid}-g)`} stroke="#8A6508" strokeWidth="1" />
      <circle cx="12" cy="12" r="8" fill="none" stroke="#FFF3B0" strokeOpacity="0.7" strokeWidth="0.8" />
      <text
        x="12"
        y="16.6"
        textAnchor="middle"
        fontSize="12.5"
        fontWeight="800"
        fill="#7A5206"
        fontFamily="'Noto Sans Bengali', 'Hind Siliguri', sans-serif"
      >
        ৳
      </text>
    </svg>
  );
}
