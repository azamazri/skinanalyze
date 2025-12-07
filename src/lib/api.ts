// API types
export interface QuizAnswers {
  "skin-type": string;
  concerns: string;
  routine: string;
  budget: string;
}

export interface SubmitQuizPayload {
  userId: string;
  answers: QuizAnswers;
}

export interface SubmitQuizResponse {
  analysisId: string;
}

export interface ProductRecommendation {
  name: string;
  type: string;
  description: string;
  time: "morning" | "evening" | "both";
  reason?: string;
}

export interface AnalysisResult {
  analysisId: string;
  inferredSkinType: string;
  recommendations: ProductRecommendation[];
  timestamp: string;
  status?: "pending" | "completed";
}

// API client functions
const API_BASE = import.meta.env.VITE_API_BASE || "";

export const submitQuiz = async (payload: SubmitQuizPayload): Promise<SubmitQuizResponse> => {
  if (!API_BASE) {
    throw new Error("MOCK_MODE");
  }

  const response = await fetch(`${API_BASE}/submit-quiz`, {
    method: "POST",
    headers: {
      "Content-Type": "application/json",
    },
    body: JSON.stringify(payload),
  });

  if (!response.ok) {
    const errorText = await response.text().catch(() => "Unknown error");
    throw new Error(`Failed to submit quiz: ${response.status} ${errorText}`);
  }

  return response.json();
};

export const getResult = async (analysisId: string): Promise<AnalysisResult> => {
  if (!API_BASE) {
    throw new Error("MOCK_MODE");
  }

  const response = await fetch(`${API_BASE}/result/${analysisId}`, {
    method: "GET",
    headers: {
      "Content-Type": "application/json",
    },
  });

  if (!response.ok) {
    const errorText = await response.text().catch(() => "Unknown error");
    throw new Error(`Failed to get result: ${response.status} ${errorText}`);
  }

  return response.json();
};

// Mock data for client-only mode
export const getMockRecommendations = (answers: QuizAnswers): ProductRecommendation[] => {
  return [
    {
      name: "Gentle Foam Cleanser",
      type: "Step 1: Cleanse",
      description: "Removes impurities without stripping natural oils",
      time: "both",
      reason: "Suitable for all skin types",
    },
    {
      name: "Hydrating Essence Toner",
      type: "Step 2: Tone",
      description: "Balances pH and preps skin for absorption",
      time: "both",
      reason: "Enhances product absorption",
    },
    {
      name: answers.concerns === "aging" ? "Retinol Serum" : "Vitamin C Brightening Serum",
      type: "Step 3: Treat",
      description: answers.concerns === "aging" 
        ? "Promotes cell turnover for youthful skin" 
        : "Targets dark spots and boosts radiance",
      time: answers.concerns === "aging" ? "evening" : "morning",
      reason: `Addresses your ${answers.concerns} concerns`,
    },
    {
      name: "Barrier Repair Cream",
      type: "Step 4: Moisturize",
      description: "Locks in hydration and strengthens skin barrier",
      time: "both",
      reason: "Essential for all skin types",
    },
    {
      name: "Invisible Shield SPF 50",
      type: "Step 5: Protect",
      description: "Broad spectrum protection, no white cast",
      time: "morning",
      reason: "Daily sun protection is crucial",
    },
  ];
};
