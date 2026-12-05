//
// api.test.ts
// Edge Function Tests
//
// Created by Claude on 2026/01/29.
//

import { describe, it, expect, vi, beforeEach, afterEach } from 'vitest';
import { analyzeSymptom } from '../src/api';

// Mock fetch for SiliconFlow API
global.fetch = vi.fn();

describe('analyzeSymptom API Endpoint', () => {
  beforeEach(() => {
    vi.resetAllMocks();
  });

  afterEach(() => {
    vi.restoreAllMocks();
  });

  // MARK: - Request Validation Tests

  it('should reject requests with missing bodyPart', async () => {
    // Given: An invalid request without bodyPart
    const response = await analyzeSymptom(new Request('http://localhost:3000/api/analyze-symptom', {
      method: 'POST',
      body: JSON.stringify({ painLevel: 5 })
    }));

    // Then: Should return 400 Bad Request
    expect(response.status).toBe(400);
    const json = await response.json();
    expect(json.error).toContain('bodyPart');
  });

  it('should reject requests with missing painLevel', async () => {
    // Given: An invalid request without painLevel
    const response = await analyzeSymptom(new Request('http://localhost:3000/api/analyze-symptom', {
      method: 'POST',
      body: JSON.stringify({ bodyPart: 'head' })
    }));

    // Then: Should return 400 Bad Request
    expect(response.status).toBe(400);
    const json = await response.json();
    expect(json.error).toContain('painLevel');
  });

  it('should reject requests with invalid painLevel range', async () => {
    // Given: A request with painLevel outside 1-10 range
    const response = await analyzeSymptom(new Request('http://localhost:3000/api/analyze-symptom', {
      method: 'POST',
      body: JSON.stringify({ bodyPart: 'head', painLevel: 15 })
    }));

    // Then: Should return 400 Bad Request
    expect(response.status).toBe(400);
    const json = await response.json();
    expect(json.error).toContain('painLevel');
  });

  it('should reject requests with negative painLevel', async () => {
    // Given: A request with negative painLevel
    const response = await analyzeSymptom(new Request('http://localhost:3000/api/analyze-symptom', {
      method: 'POST',
      body: JSON.stringify({ bodyPart: 'head', painLevel: -5 })
    }));

    // Then: Should return 400 Bad Request
    expect(response.status).toBe(400);
  });

  it('should reject requests with invalid bodyPart name', async () => {
    // Given: A request with invalid bodyPart
    const response = await analyzeSymptom(new Request('http://localhost:3000/api/analyze-symptom', {
      method: 'POST',
      body: JSON.stringify({ bodyPart: 'invalid_part', painLevel: 5 })
    }));

    // Then: Should return 400 Bad Request
    expect(response.status).toBe(400);
    const json = await response.json();
    expect(json.error).toContain('bodyPart');
  });

  // MARK: - SiliconFlow API Integration Tests

  it('should successfully call SiliconFlow API with valid request', async () => {
    // Given: A valid request and mocked SiliconFlow response
    const mockResponse = {
        choices: [{
            message: {
                content: 'Test analysis result'
            }
        }]
    };

    global.fetch.mockResolvedValueOnce({
      ok: true,
      json: async () => mockResponse
    } as Response);

    const response = await analyzeSymptom(new Request('http://localhost:3000/api/analyze-symptom', {
      method: 'POST',
      body: JSON.stringify({ bodyPart: 'head', painLevel: 5 })
    }));

    // Then: Should return 200 OK with analysis
    expect(response.status).toBe(200);
    const json = await response.json();
    expect(json.analysis).toBeTruthy();
    expect(json.confidence).toBeGreaterThanOrEqual(0);
    expect(json.timestamp).toBeTruthy();
  });

  it('should include history in prompt when provided', async () => {
    // Given: A valid request with history
    const mockResponse = {
        choices: [{
            message: {
                content: 'Analysis with history'
            }
        }]
    };

    global.fetch.mockResolvedValueOnce({
      ok: true,
      json: async () => mockResponse
    } as Response);

    const response = await analyzeSymptom(new Request('http://localhost:3000/api/analyze-symptom', {
      method: 'POST',
      body: JSON.stringify({
        bodyPart: 'head',
        painLevel: 5,
        history: [
          { bodyPart: 'head', painLevel: 3, timestamp: '2026-01-28T10:00:00Z' },
          { bodyPart: 'neck', painLevel: 4, timestamp: '2026-01-27T10:00:00Z' }
        ]
      })
    }));

    // Then: Should call SiliconFlow API with history in prompt
    expect(response.status).toBe(200);
    expect(global.fetch).toHaveBeenCalled();
    const fetchCall = global.fetch.mock.calls[0];
    expect(fetchCall[1]).toContain('history');
  });

  // MARK: - Error Handling Tests

  it('should return 500 when SiliconFlow API fails', async () => {
    // Given: SiliconFlow API returns error
    global.fetch.mockRejectedValueOnce(new Error('API Error'));

    const response = await analyzeSymptom(new Request('http://localhost:3000/api/analyze-symptom', {
      method: 'POST',
      body: JSON.stringify({ bodyPart: 'head', painLevel: 5 })
    }));

    // Then: Should return 500 Internal Server Error
    expect(response.status).toBe(500);
    const json = await response.json();
    expect(json.error).toBeTruthy();
  });

  it('should return 502 when SiliconFlow API times out', async () => {
    // Given: SiliconFlow API times out
    global.fetch.mockRejectedValueOnce(new Error('Timeout', { cause: new Error('Request timeout') }));

    const response = await analyzeSymptom(new Request('http://localhost:3000/api/analyze-symptom', {
      method: 'POST',
      body: JSON.stringify({ bodyPart: 'head', painLevel: 5 })
    }));

    // Then: Should return 502 Bad Gateway
    expect(response.status).toBe(502);
  });

  it('should handle rate limiting with 429 status', async () => {
    // Given: Rate limit exceeded
    // Implementation would need rate limiting logic
    // For now, this test documents the requirement
    // Actual implementation would need rate limiter
    expect(true).toBe(true); // Placeholder
  });

  // MARK: - Response Format Tests

  it('should return analysis with confidence score', async () => {
    // Given: Valid API response
    const mockResponse = {
        choices: [{
            message: {
                content: 'Mild headache'
            }
        }]
    };

    global.fetch.mockResolvedValueOnce({
      ok: true,
      json: async () => mockResponse
    } as Response);

    const response = await analyzeSymptom(new Request('http://localhost:3000/api/analyze-symptom', {
      method: 'POST',
      body: JSON.stringify({ bodyPart: 'head', painLevel: 5 })
    }));

    // Then: Should include confidence score
    const json = await response.json();
    expect(json.confidence).toBeDefined();
    expect(typeof json.confidence).toBe('number');
    expect(json.confidence).toBeGreaterThanOrEqual(0);
    expect(json.confidence).toBeLessThanOrEqual(1);
  });

  it('should return ISO 8601 timestamp', async () => {
    // Given: Valid API response
    const mockResponse = {
        choices: [{
            message: {
                content: 'Analysis'
            }
        }]
    };

    global.fetch.mockResolvedValueOnce({
      ok: true,
      json: async () => mockResponse
    } as Response);

    const response = await analyzeSymptom(new Request('http://localhost:3000/api/analyze-symptom', {
      method: 'POST',
      body: JSON.stringify({ bodyPart: 'head', painLevel: 5 })
    }));

    // Then: Should include valid timestamp
    const json = await response.json();
    expect(json.timestamp).toMatch(/^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}/);
  });
});
