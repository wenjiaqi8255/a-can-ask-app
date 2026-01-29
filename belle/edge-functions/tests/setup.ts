//
// setup.ts
// Test setup file
//
// Created by Claude on 2026/01/29.
//

import { vi } from 'vitest';

// Mock fetch globally
global.fetch = vi.fn();

// Mock environment variables
process.env.SILICONFLOW_API_KEY = 'test-api-key';
