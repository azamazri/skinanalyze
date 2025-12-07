import { useEffect, useState } from "react";
import { useLocation, useNavigate } from "react-router-dom";
import { Button } from "@/components/ui/button";
import { ArrowLeft, Droplets, Sun, Moon, Sparkles, Loader2, AlertCircle } from "lucide-react";
import { cn } from "@/lib/utils";
import { getResult, getMockRecommendations, type ProductRecommendation, type QuizAnswers } from "@/lib/api";
import { Alert, AlertDescription } from "@/components/ui/alert";

const Results = () => {
  const navigate = useNavigate();
  const location = useLocation();
  const { analysisId, answers } = location.state || {};

  const [recommendations, setRecommendations] = useState<ProductRecommendation[]>([]);
  const [skinType, setSkinType] = useState<string>("");
  const [isLoading, setIsLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);
  const [pollingAttempts, setPollingAttempts] = useState(0);

  const maxPollingAttempts = 12;
  const pollingInterval = 700;

  useEffect(() => {
    const fetchResults = async () => {
      // If no analysisId, use mock mode
      if (!analysisId) {
        console.log("No analysisId found, using mock recommendations");
        if (answers) {
          const mockRecs = getMockRecommendations(answers as QuizAnswers);
          setRecommendations(mockRecs);
          setSkinType((answers as QuizAnswers)["skin-type"] || "normal");
        }
        setIsLoading(false);
        return;
      }

      // Poll for results
      let attempts = 0;
      const poll = async () => {
        try {
          attempts++;
          setPollingAttempts(attempts);

          const result = await getResult(analysisId);

          if (result.inferredSkinType && result.recommendations) {
            // Results ready
            setRecommendations(result.recommendations);
            setSkinType(result.inferredSkinType);
            setIsLoading(false);
          } else if (attempts >= maxPollingAttempts) {
            // Timeout
            setError("Analysis is taking longer than expected. Please try again later.");
            setIsLoading(false);
          } else {
            // Continue polling
            setTimeout(poll, pollingInterval);
          }
        } catch (err) {
          if (attempts >= maxPollingAttempts) {
            setError(err instanceof Error ? err.message : "Failed to load results");
            setIsLoading(false);
          } else {
            // Retry on error
            setTimeout(poll, pollingInterval);
          }
        }
      };

      poll();
    };

    fetchResults();
  }, [analysisId, answers]);

  // Icon mapping
  const getIcon = (time: string) => {
    if (time === "morning") return Sun;
    if (time === "evening") return Moon;
    return Droplets;
  };

  if (isLoading) {
    return (
      <main className="min-h-screen bg-background flex flex-col items-center justify-center p-6">
        <div className="text-center">
          <Loader2 className="w-16 h-16 text-primary animate-spin mx-auto mb-4" />
          <h2 className="text-2xl font-serif text-foreground mb-2">Analyzing Your Skin</h2>
          <p className="text-muted-foreground">
            Creating your personalized routine...
          </p>
          {pollingAttempts > 0 && (
            <p className="text-xs text-muted-foreground mt-2">
              Attempt {pollingAttempts} of {maxPollingAttempts}
            </p>
          )}
        </div>
      </main>
    );
  }

  if (error) {
    return (
      <main className="min-h-screen bg-background flex flex-col items-center justify-center p-6">
        <div className="max-w-md w-full">
          <Alert variant="destructive">
            <AlertCircle className="h-4 w-4" />
            <AlertDescription>{error}</AlertDescription>
          </Alert>
          <Button
            variant="outline"
            className="w-full mt-4"
            onClick={() => navigate("/")}
          >
            <ArrowLeft className="w-4 h-4 mr-2" />
            Start Over
          </Button>
        </div>
      </main>
    );
  }

  return (
    <main className="min-h-screen bg-background">
      {/* Header */}
      <header className="p-6 sticky top-0 bg-background/80 backdrop-blur-sm z-10">
        <button
          onClick={() => navigate("/")}
          className="flex items-center gap-2 text-muted-foreground hover:text-foreground transition-colors"
        >
          <ArrowLeft className="w-5 h-5" />
          <span className="text-sm">Start Over</span>
        </button>
      </header>

      {/* Hero */}
      <div className="px-6 pb-8 text-center">
        <div 
          className="w-20 h-20 rounded-full bg-primary/10 flex items-center justify-center mx-auto mb-6 opacity-0 animate-fade-in"
          style={{ animationDelay: "100ms", animationFillMode: "forwards" }}
        >
          <Sparkles className="w-10 h-10 text-primary" />
        </div>
        <h1 
          className="text-3xl md:text-4xl font-serif text-foreground mb-3 opacity-0 animate-fade-in-up"
          style={{ animationDelay: "200ms", animationFillMode: "forwards" }}
        >
          Your Perfect Routine
        </h1>
        <p 
          className="text-muted-foreground max-w-sm mx-auto opacity-0 animate-fade-in-up"
          style={{ animationDelay: "300ms", animationFillMode: "forwards" }}
        >
          Based on your <span className="font-medium text-primary">{skinType}</span> skin profile
        </p>
      </div>

      {/* Routine Tabs */}
      <div className="px-6 mb-6">
        <div 
          className="flex gap-4 justify-center opacity-0 animate-fade-in"
          style={{ animationDelay: "400ms", animationFillMode: "forwards" }}
        >
          <div className="flex items-center gap-2 px-4 py-2 bg-secondary rounded-full">
            <Sun className="w-4 h-4 text-primary" />
            <span className="text-sm font-medium text-secondary-foreground">Morning</span>
          </div>
          <div className="flex items-center gap-2 px-4 py-2 bg-secondary rounded-full">
            <Moon className="w-4 h-4 text-primary" />
            <span className="text-sm font-medium text-secondary-foreground">Evening</span>
          </div>
        </div>
      </div>

      {/* Product List */}
      <div className="px-6 pb-8 max-w-md mx-auto">
        <div className="space-y-4">
          {recommendations.map((product, index) => {
            const Icon = getIcon(product.time);
            return (
              <div
                key={`${product.name}-${index}`}
                className={cn(
                  "p-5 rounded-2xl bg-card border border-border opacity-0 animate-fade-in-up",
                  "hover:border-primary/30 transition-all duration-300"
                )}
                style={{ animationDelay: `${500 + index * 100}ms`, animationFillMode: "forwards" }}
              >
                <div className="flex gap-4">
                  <div className="w-12 h-12 rounded-xl bg-secondary flex items-center justify-center flex-shrink-0">
                    <Icon className="w-5 h-5 text-primary" />
                  </div>
                  <div className="flex-1">
                    <div className="flex items-start justify-between gap-2">
                      <div>
                        <p className="text-xs text-primary font-medium uppercase tracking-wider">
                          {product.type}
                        </p>
                        <h3 className="font-serif text-lg text-foreground mt-1">
                          {product.name}
                        </h3>
                        <p className="text-sm text-muted-foreground mt-1">
                          {product.description}
                        </p>
                        {product.reason && (
                          <p className="text-xs text-primary/70 mt-2 italic">
                            💡 {product.reason}
                          </p>
                        )}
                      </div>
                    </div>
                    <div className="flex gap-2 mt-3">
                      {(product.time === "morning" || product.time === "both") && (
                        <span className="inline-flex items-center gap-1 text-xs px-2 py-1 rounded-full bg-secondary text-secondary-foreground">
                          <Sun className="w-3 h-3" /> AM
                        </span>
                      )}
                      {(product.time === "evening" || product.time === "both") && (
                        <span className="inline-flex items-center gap-1 text-xs px-2 py-1 rounded-full bg-secondary text-secondary-foreground">
                          <Moon className="w-3 h-3" /> PM
                        </span>
                      )}
                    </div>
                  </div>
                </div>
              </div>
            );
          })}
        </div>
      </div>

      {/* CTA */}
      <div 
        className="sticky bottom-0 p-6 bg-gradient-to-t from-background via-background to-transparent"
      >
        <Button
          variant="hero"
          size="xl"
          className="w-full max-w-md mx-auto flex"
          onClick={() => navigate("/")}
        >
          Save My Routine
        </Button>
      </div>
    </main>
  );
};

export default Results;
