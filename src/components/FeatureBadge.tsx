import { LucideIcon } from "lucide-react";

interface FeatureBadgeProps {
  icon: LucideIcon;
  label: string;
  delay?: number;
}

const FeatureBadge = ({ icon: Icon, label, delay = 0 }: FeatureBadgeProps) => {
  return (
    <div 
      className="flex flex-col items-center gap-3 opacity-0 animate-fade-in-up"
      style={{ animationDelay: `${delay}ms`, animationFillMode: 'forwards' }}
    >
      <div className="w-14 h-14 rounded-full bg-secondary flex items-center justify-center text-primary transition-transform duration-300 hover:scale-110">
        <Icon className="w-6 h-6" strokeWidth={1.5} />
      </div>
      <span className="text-sm text-muted-foreground font-medium tracking-wide">
        {label}
      </span>
    </div>
  );
};

export default FeatureBadge;
