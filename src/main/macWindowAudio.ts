/*
 * Vesktop, a desktop app aiming to give you a snappier Discord Experience
 * Copyright (c) 2026 Vendicated and Vesktop contributors
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import { execFile } from "child_process";
import { join } from "path";
import { promisify } from "util";

import { app } from "electron";

const execFileAsync = promisify(execFile);

export async function getMacWindowAudioDevices(sourceIds: string[]) {
    const nativeWindowIds = new Map<string, string>();
    for (const sourceId of sourceIds) {
        const match = /^window:([1-9]\d*):/.exec(sourceId);
        if (match) nativeWindowIds.set(sourceId, match[1]);
    }

    const devices = new Map<string, string>();
    if (!nativeWindowIds.size) return devices;

    try {
        const helper = join(app.isPackaged ? process.resourcesPath : join(__dirname, ".."), "mac-window-owners");
        const { stdout } = await execFileAsync(helper, [...nativeWindowIds.values()], { timeout: 2000 });
        const owners = JSON.parse(stdout) as Record<string, { bundle: string; pid: number }>;

        for (const [sourceId, windowId] of nativeWindowIds) {
            const owner = owners[windowId];
            if (!owner || !/^[\w.-]+$/.test(owner.bundle) || !Number.isInteger(owner.pid) || owner.pid <= 0) continue;
            // Sharing Vesktop's own output would send callers their own voices.
            if (owner.pid === process.pid) continue;
            devices.set(sourceId, `applicationLoopback:${owner.bundle}:${owner.pid}`);
        }
    } catch (error) {
        console.warn("Could not resolve macOS window audio sources:", error);
    }

    return devices;
}
