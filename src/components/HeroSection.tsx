import { Sparkles, Clock, Heart } from "lucide-react";
import { Button } from "@/components/ui/button";
import FeatureBadge from "./FeatureBadge";
import heroImage from "@/assets/hero-serum.jpg";
import { useNavigate } from "react-router-dom";

const HeroSection = () => {
  const navigate = useNavigate();

  return (
    <section className="min-h-screen flex flex-col items-center justify-center px-6 py-12 bg-background">
      {/* Hero Image */}
      <div 
        className="w-full max-w-md aspect-square rounded-b-[40%] overflow-hidden mb-8 opacity-0 animate-fade-in"
        style={{ animationDelay: '100ms', animationFillMode: 'forwards' }}
      >
        <img
          src={heroImage}
          alt="Luxury skincare serum bottle on sand"
          className="w-full h-full object-cover animate-float"
        />
      </div>

      {/* Content */}
      <div className="text-center max-w-md mx-auto space-y-6">
        {/* Heading */}
        <div 
          className="space-y-1 opacity-0 animate-fade-in-up"
          style={{ animationDelay: '300ms', animationFillMode: 'forwards' }}
        >
          <h1 className="text-3xl md:text-4xl font-serif text-foreground/80 font-light tracking-wide">
            Discover Your Perfect
          </h1>
          <h2 className="text-4xl md:text-5xl font-serif italic text-primary font-normal">
            Skincare Routine
          </h2>
        </div>

        {/* Divider */}
        <div 
          className="w-16 h-0.5 bg-primary/30 mx-auto opacity-0 animate-fade-in"
          style={{ animationDelay: '500ms', animationFillMode: 'forwards' }}
        />

        {/* Subtitle */}
        <p 
          className="text-muted-foreground text-base leading-relaxed opacity-0 animate-fade-in-up"
          style={{ animationDelay: '600ms', animationFillMode: 'forwards' }}
        >
          Personalized routine tailored to your unique skin
        </p>

        {/* Feature Badges */}
        <div className="flex items-center justify-center gap-8 pt-6">
          <FeatureBadge icon={Sparkles} label="AI Powered" delay={700} />
          <FeatureBadge icon={Clock} label="2 Min Quiz" delay={800} />
          <FeatureBadge icon={Heart} label="Personalized" delay={900} />
        </div>

        {/* CTA Button */}
        <div 
          className="pt-8 opacity-0 animate-slide-up"
          style={{ animationDelay: '1000ms', animationFillMode: 'forwards' }}
        >
          <Button
            variant="hero"
            size="xl"
            className="w-full max-w-xs"
            onClick={() => navigate('/quiz')}
          >
            Start Your Journey
          </Button>
          <p className="text-sm text-muted-foreground mt-4">
            Free • Takes less than 2 minutes
          </p>
        </div>
      </div>
    </section>
  );
};

export default HeroSection;
