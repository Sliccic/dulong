import { USER_AGENT } from "./constants.mjs";
import { fetch } from "./deps.mjs";
import { failureText, mergeHeaders } from "./llm.mjs";
import { log } from "./log.mjs";
import { readState, saveBalance } from "./state.mjs";
import { isAIHubURL } from "./urls.mjs";

/** 余额缓存多久（毫秒）。账号信息、面板每次打开都会问，缓存能避免反复请求 */
const TTL = 5 * 60 * 1000;
const SYMBOLS = { CNY: "¥", USD: "$" };

/**
 * 把金额格式化成 ¥110.00 这样的文本。
 * @param {string} currency 币种代码，如 CNY
 * @param {string|number} value 金额
 * @returns {string} 格式化后的文本；金额不是数字时返回空字符串
 */
function money(currency, value) {
	if (value === null || value === undefined || value === "" || typeof value === "boolean") return "";
	const amount = Number(value);
	if (!Number.isFinite(amount)) return "";
	const symbol = SYMBOLS[currency];
	return symbol ? `${symbol}${amount.toFixed(2)}` : `${amount.toFixed(2)} ${currency}`;
}

/**
 * 解析 AIHub（Sub2API）GET /v1/usage 返回的余额信息。
 * 兼容钱包/通用模式（remaining / balance）与限额 Key 模式（mode === "quota_limited"）。
 * @param {object} json 接口返回的 JSON
 * @returns {string} 格式化后的余额文本；读不到有效余额时返回空字符串
 */
function readAIHub(json) {
	if (!json || typeof json !== "object") return "";
	const currency = typeof json.unit === "string" && json.unit.trim() ? json.unit.trim().toUpperCase() : "USD";
	const raw = json.mode === "quota_limited" ? json.quota?.remaining : (json.remaining ?? json.balance);
	const text = money(currency, raw);
	if (!text) return "";
	const low = json.isValid === false || json.status === "quota_exhausted" || json.status === "expired" || Number(raw) <= 0;
	return low ? `${text}（余额不足）` : text;
}

/**
 * 各家查余额的接口。只收录有公开文档的；想再支持一家，在这里加一项，read 把返回的 JSON 变成一段文字。
 * DeepSeek：GET /user/balance，返回 { is_available, balance_infos: [{ currency, total_balance, ... }] }。
 */
const SOURCES = {
	deepseek: {
		url: "https://api.deepseek.com/user/balance",
		read(json) {
			const text = (json.balance_infos ?? [])
				.map(info => money(info.currency, info.total_balance))
				.filter(Boolean)
				.join(" / ");
			return text && json.is_available === false ? `${text}（余额不足）` : text;
		},
	},
};

/**
 * 找到这家配置对应的余额查询源。先查内置服务商，再识别支持公开 Key 余额接口的中转站。
 * @param {{provider?:string,baseURL?:string}|undefined} cfg resolveConfig 的结果
 * @returns {{url:string,read:(json:object)=>string}|undefined} 查询源；不支持时为 undefined
 */
function resolveSource(cfg) {
	if (Object.hasOwn(SOURCES, cfg?.provider)) return SOURCES[cfg.provider];
	if (cfg?.baseURL && isAIHubURL(cfg.baseURL)) return { url: "https://aihub.dog/v1/usage", read: readAIHub };
	return undefined;
}

/**
 * 密钥的指纹，用来判断缓存的余额是不是这把密钥的。只存指纹，不存密钥本身。
 * @param {string} key 密钥
 * @returns {string} 十六进制指纹
 */
function fingerprint(key) {
	let hash = 5381;
	for (let i = 0; i < key.length; i++) hash = ((hash << 5) + hash + key.charCodeAt(i)) | 0;
	return (hash >>> 0).toString(16);
}

/** 缓存的余额属于哪个账号：服务商 + 接口地址 + 密钥指纹 */
const balanceId = (cfg, source) => `${cfg.provider}:${source.url}:${fingerprint(cfg.key)}`;

/**
 * 这家服务商能不能查余额。
 * @param {{provider?:string,baseURL?:string}} cfg resolveConfig 的成功结果
 * @returns {boolean} 能查返回 true
 */
export const supportsBalance = cfg => Boolean(resolveSource(cfg));

/**
 * 只读缓存里的余额，不发请求。
 * @param {object} cfg resolveConfig 的成功结果
 * @returns {string|undefined} 缓存的余额文本；这家不支持、没有缓存、或缓存是别的密钥的，都是 undefined
 */
export function cachedBalance(cfg) {
	const source = resolveSource(cfg);
	if (!source || !cfg.key) return undefined;
	const saved = readState().balance;
	return saved?.id === balanceId(cfg, source) ? saved.text : undefined;
}

/**
 * 查询余额，带缓存；查不到时不报错，退回上一次的结果或返回 undefined。
 * @param {object} cfg resolveConfig 的成功结果
 * @param {{force?:boolean,timeout?:number}} [options] force 为 true 时忽略缓存；timeout 是请求超时（秒）
 * @returns {Promise<string|undefined>} 如 ¥110.00；这家不支持或查不到时为 undefined
 */
export async function getBalance(cfg, { force = false, timeout = 5 } = {}) {
	const source = resolveSource(cfg);
	if (!source || !cfg.key) return undefined;
	const id = balanceId(cfg, source);
	const saved = readState().balance;
	const cached = saved?.id === id ? saved : undefined;
	if (cached && !force && Date.now() - cached.t < TTL) return cached.text;
	try {
		const response = await fetch({
			url: source.url,
			method: "GET",
			headers: mergeHeaders({ Authorization: `Bearer ${cfg.key}`, Accept: "application/json", "User-Agent": cfg.userAgent || USER_AGENT }, cfg.headers),
			timeout,
			...(cfg.policy && { policy: cfg.policy }),
		});
		if (response.status < 200 || response.status >= 300) throw new Error(`HTTP ${response.status}`);
		const text = source.read(JSON.parse(response.body));
		if (!text) throw new Error("返回里没有余额");
		saveBalance({ id, text });
		return text;
	} catch (error) {
		log.warn(`查询余额失败：${failureText(error)}`);
		return cached?.text;
	}
}
