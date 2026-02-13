-- ROB AVALON ULTRA V13 FIXED
-- Fluxo:
-- 1) Candle toca linha M15 -> pinta candle + bolinha
-- 2) Na vela seguinte -> seta de entrada + cor de entrada

instrument {
    name = "Robo Avalon Ultra V13 Fixed",
    overlay = true
}

input_group { "Visual",
    cor_res = input { default = "#FF0000", type = input.color },
    cor_sup = input { default = "#00FF00", type = input.color },
    cor_alerta = input { default = "#FFCC00", type = input.color },
    cor_entrada_venda = input { default = "#8B0000", type = input.color },
    cor_entrada_compra = input { default = "#006400", type = input.color },
    largura_linha = input(2, "Grossura da Linha")
}

input_group { "Estrategia",
    pavio_minimo = input(20, "Pavio Minimo %"),
    buffer_zona = input(0.01, "Zona de Proximidade %")
}

function calc_pavio_superior(o, h, l, c)
    local t = h - l
    if t > 0 then
        return ((h - math.max(o, c)) / t) * 100
    end
    return 0
end

function calc_pavio_inferior(o, h, l, c)
    local t = h - l
    if t > 0 then
        return ((math.min(o, c) - l) / t) * 100
    end
    return 0
end

local m1 = security(current_ticker_id, "1m")
local m15 = security(current_ticker_id, "15m")
local ma21 = sma(close, 21)

if m1 and m15 then
    local res_m15 = m15.high[1]
    local sup_m15 = m15.low[1]

    plot(res_m15, "Resistencia M15", cor_res, largura_linha, 0, style.levels, na_mode.continue)
    plot(sup_m15, "Suporte M15", cor_sup, largura_linha, 0, style.levels, na_mode.continue)
    plot(ma21, "Media 21", "#FFA500", 1)

    -- ALERTA na vela atual
    local toque_res_agora = m1.high[0] >= (res_m15 * (1 - (buffer_zona / 100)))
    local toque_sup_agora = m1.low[0] <= (sup_m15 * (1 + (buffer_zona / 100)))

    if toque_res_agora then
        paint_candle(cor_res)
        plot_shape(1, "Alerta Venda", shape_style.circle, shape_size.normal, cor_alerta, shape_location.abovebar)
    end

    if toque_sup_agora then
        paint_candle(cor_sup)
        plot_shape(1, "Alerta Compra", shape_style.circle, shape_size.normal, cor_alerta, shape_location.belowbar)
    end

    -- CONFIRMACAO na vela fechada (index 1)
    local pavio_sup = calc_pavio_superior(m1.open[1], m1.high[1], m1.low[1], m1.close[1])
    local pavio_inf = calc_pavio_inferior(m1.open[1], m1.high[1], m1.low[1], m1.close[1])

    local engolfo_alta = m1.close[1] > m1.open[1]
        and m1.close[2] < m1.open[2]
        and m1.open[1] <= m1.close[2]
        and m1.close[1] >= m1.open[2]

    local engolfo_baixa = m1.close[1] < m1.open[1]
        and m1.close[2] > m1.open[2]
        and m1.open[1] >= m1.close[2]
        and m1.close[1] <= m1.open[2]

    local toque_res_1 = m1.high[1] >= (res_m15 * (1 - (buffer_zona / 100)))
    local toque_sup_1 = m1.low[1] <= (sup_m15 * (1 + (buffer_zona / 100)))

    -- Regra flexivel para nao sumir seta:
    -- tocou + (pavio OU engolfo OU candle de rejeicao)
    local rejeicao_venda = (m1.close[1] <= m1.open[1])
    local rejeicao_compra = (m1.close[1] >= m1.open[1])

    local confirma_venda = toque_res_1 and (pavio_sup >= pavio_minimo or engolfo_baixa or rejeicao_venda)
    local confirma_compra = toque_sup_1 and (pavio_inf >= pavio_minimo or engolfo_alta or rejeicao_compra)

    -- SETA na vela seguinte + COR DO CANDLE DE ENTRADA
    if confirma_venda then
        paint_candle(cor_entrada_venda)
        plot_shape(1, "ENTRADA PUT", shape_style.arrowdown, shape_size.huge, cor_entrada_venda, shape_location.abovebar, 0, "VENDA", "#FFFFFF")
    end

    if confirma_compra then
        paint_candle(cor_entrada_compra)
        plot_shape(1, "ENTRADA CALL", shape_style.arrowup, shape_size.huge, cor_entrada_compra, shape_location.belowbar, 0, "COMPRA", "#FFFFFF")
    end
end
