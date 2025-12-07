import { useState } from "react";
import { Button } from "@/components/ui/button";
import { ArrowLeft, ArrowRight, Check, Sparkles, Loader2, AlertCircle } from "lucide-react";
import { useNavigate } from "react-router-dom";
import { cn } from "@/lib/utils";
import { submitQuiz, type QuizAnswers } from "@/lib/api";
import { Alert, AlertDescription } from "@/components/ui/alert";

interface QuizOption {
  id: string;
  label: string;
  description?: string;
}

interface QuizQuestion {
  id: keyof QuizAnswers;
  question: string;
  options: QuizOption[];
}

const quizQuestions: QuizQuestion[] = [
  {
    id: "skin-type",
    question: "What's your skin type?",
    options: [
      { id: "oily", label: "Oily", description: "Shiny, enlarged pores" },
      { id: "dry", label: "Dry", description: "Tight, flaky skin" },
      { id: "combination", label: "Combination", description: "Oily T-zone, dry cheeks" },
      { id: "normal", label: "Normal", description: "Balanced, few issues" },
    ],
  },
  {
    id: "concerns",
    question: "What's your main skin concern?",
    options: [
      { id: "acne", label: "Acne & Breakouts", description: "Pimples, blackheads" },
      { id: "aging", label: "Anti-Aging", description: "Wrinkles, fine lines" },
      { id: "pigmentation", label: "Dark Spots", description: "Uneven skin tone" },
      { id: "sensitivity", label: "Sensitivity", description: "Redness, irritation" },
    ],
  },
  {
    id: "routine",
    question: "How much time do you have for skincare?",
    options: [
      { id: "minimal", label: "Under 5 minutes", description: "Quick & easy routine" },
      { id: "moderate", label: "5-10 minutes", description: "Balanced approach" },
      { id: "extensive", label: "10+ minutes", description: "Full pamper session" },
    ],
  },
  {
    id: "budget",
    question: "What's your skincare budget?",
    options: [
      { id: "budget", label: "Budget-Friendly", description: "Affordable options" },
      { id: "mid", label: "Mid-Range", description: "Quality & value" },
      { id: "premium", label: "Premium", description: "Luxury products" },
    ],
  },
];

const Quiz = () => {
  const navigate = useNavigate();
  const [currentStep, setCurrentStep] = useState(0);
  const [answers, setAnswers] = useState<Partial<QuizAnswers>>({});
  const [isSubmitting, setIsSubmitting] = useState(false);
  const [error, setError] = useState<string | null>(null);

  const currentQuestion = quizQuestions[currentStep];
  const progress = ((currentStep + 1) / quizQuestions.length) * 100;

  const handleSelect = (optionId: string) => {
    setAnswers({ ...answers, [currentQuestion.id]: optionId });
    setError(null);
  };

  const handleNext = async () => {
    if (currentStep < quizQuestions.length - 1) {
      setCurrentStep(currentStep + 1);
    } else {
      // Submit quiz
      setIsSubmitting(true);
      setError(null);

      try {
        const response = await submitQuiz({
          userId: "guest",
          answers: answers as QuizAnswers,
        });

        // Store analysisId in sessionStorage as backup
        sessionStorage.setItem("analysisId", response.analysisId);

        // Navigate to results with analysisId
        navigate("/results", { 
          state: { 
            analysisId: response.analysisId,
            answers 
          } 
        });
      } catch (err) {
        if (err instanceof Error && err.message === "MOCK_MODE") {
          // Fallback to mock mode
          console.log("Running in mock mode - no backend configured");
          navigate("/results", { state: { answers } });
        } else {
          setError(err instanceof Error ? err.message : "Failed to submit quiz. Please try again.");
          setIsSubmitting(false);
        }
      }
    }
  };

  const handleBack = () => {
    if (currentStep > 0) {
      setCurrentStep(currentStep - 1);
      setError(null);
    } else {
      navigate("/");
    }
  };

  const isSelected = (optionId: string) => answers[currentQuestion.id] === optionId;
  const canProceed = answers[currentQuestion.id] !== undefined;

  return (
    <main className="min-h-screen bg-background flex flex-col">
      {/* Header */}
      <header className="p-6">
        <button
          onClick={handleBack}
          disabled={isSubmitting}
          className="flex items-center gap-2 text-muted-foreground hover:text-foreground transition-colors disabled:opacity-50"
        >
          <ArrowLeft className="w-5 h-5" />
          <span className="text-sm">Back</span>
        </button>
      </header>

      {/* Progress Bar */}
      <div className="px-6">
        <div className="h-1 bg-secondary rounded-full overflow-hidden">
          <div
            className="h-full bg-primary transition-all duration-500 ease-out"
            style={{ width: `${progress}%` }}
          />
        </div>
        <p className="text-xs text-muted-foreground mt-2 text-center">
          Question {currentStep + 1} of {quizQuestions.length}
        </p>
      </div>

      {/* Question Content */}
      <div className="flex-1 flex flex-col justify-center px-6 py-8 max-w-md mx-auto w-full">
        <h1 
          className="text-2xl md:text-3xl font-serif text-center text-foreground mb-8 animate-fade-in-up"
          key={currentQuestion.id}
        >
          {currentQuestion.question}
        </h1>

        {/* Error Alert */}
        {error && (
          <Alert variant="destructive" className="mb-4">
            <AlertCircle className="h-4 w-4" />
            <AlertDescription>{error}</AlertDescription>
          </Alert>
        )}

        {/* Options */}
        <div className="space-y-3">
          {currentQuestion.options.map((option, index) => (
            <button
              key={option.id}
              onClick={() => handleSelect(option.id)}
              disabled={isSubmitting}
              className={cn(
                "w-full p-4 rounded-2xl border-2 text-left transition-all duration-300 opacity-0 animate-fade-in-up disabled:opacity-50",
                isSelected(option.id)
                  ? "border-primary bg-primary/5"
                  : "border-border hover:border-primary/50 bg-card"
              )}
              style={{ animationDelay: `${index * 100}ms`, animationFillMode: 'forwards' }}
            >
              <div className="flex items-center justify-between">
                <div>
                  <p className={cn(
                    "font-medium transition-colors",
                    isSelected(option.id) ? "text-primary" : "text-foreground"
                  )}>
                    {option.label}
                  </p>
                  {option.description && (
                    <p className="text-sm text-muted-foreground mt-0.5">
                      {option.description}
                    </p>
                  )}
                </div>
                {isSelected(option.id) && (
                  <div className="w-6 h-6 rounded-full bg-primary flex items-center justify-center">
                    <Check className="w-4 h-4 text-primary-foreground" />
                  </div>
                )}
              </div>
            </button>
          ))}
        </div>
      </div>

      {/* Footer */}
      <div className="p-6 pb-8">
        <Button
          variant="hero"
          size="xl"
          className="w-full max-w-md mx-auto flex"
          onClick={handleNext}
          disabled={!canProceed || isSubmitting}
        >
          {isSubmitting ? (
            <>
              <Loader2 className="w-5 h-5 mr-2 animate-spin" />
              Analyzing...
            </>
          ) : currentStep === quizQuestions.length - 1 ? (
            <>
              See My Results
              <Sparkles className="w-5 h-5 ml-2" />
            </>
          ) : (
            <>
              Continue
              <ArrowRight className="w-5 h-5 ml-2" />
            </>
          )}
        </Button>
      </div>
    </main>
  );
};

export default Quiz;
