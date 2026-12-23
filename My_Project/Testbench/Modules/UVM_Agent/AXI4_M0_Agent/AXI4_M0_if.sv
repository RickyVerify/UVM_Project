//***************************************************************************
//Project      : My_Project
//Filename     : AXI4_M0_if.sv
//Created by   : name_surname
//Description  : Interfaccia AXI4 Full per l'agente AXI4_M0
//Revision     : 1.0.0
//**************************************************************************

interface AXI4_M0_if #(parameter int ADDR_W = 32,
                       parameter int DATA_W = 64,
                       parameter int ID_W   = 4,
                       parameter int USER_W = 1
                      ) (input logic aclk, input logic aresetn);

    localparam int STRB_W = DATA_W/8;

    //-----------------------------------------------------------------------
    // SEGNALI DEL BUS
    //-----------------------------------------------------------------------
    // Convenzione: AW = write address, W = write data, B = write response,
    //              AR = read address,  R = read data

    // -- Write Address (AW): il master dice DOVE e COME scrivere --------------
    logic [ID_W-1:0]   awid    ;
    logic [ADDR_W-1:0] awaddr  ;
    logic [7:0]        awlen   ;
    logic [2:0]        awsize  ;
    logic [1:0]        awburst ;
    logic              awlock  ;
    logic [3:0]        awcache ;
    logic [2:0]        awprot  ;
    logic [3:0]        awqos   ;
    logic [3:0]        awregion;
    logic [USER_W-1:0] awuser  ;
    logic              awvalid ;
    logic              awready ;

    // -- Write Data (W): i dati da scrivere -----------------------------------
    logic [DATA_W-1:0] wdata   ;
    logic [STRB_W-1:0] wstrb   ;
    logic              wlast   ;
    logic [USER_W-1:0] wuser   ;
    logic              wvalid  ;
    logic              wready  ;

    // -- Write Response (B): lo slave conferma la scrittura -------------------
    logic [ID_W-1:0]   bid     ;
    logic [1:0]        bresp   ;
    logic [USER_W-1:0] buser   ;
    logic              bvalid  ;
    logic              bready  ;

    // -- Read Address (AR): il master dice DOVE e COME leggere ----------------
    logic [ID_W-1:0]   arid    ;
    logic [ADDR_W-1:0] araddr  ;
    logic [7:0]        arlen   ;
    logic [2:0]        arsize  ;
    logic [1:0]        arburst ;
    logic              arlock  ;
    logic [3:0]        arcache ;
    logic [2:0]        arprot  ;
    logic [3:0]        arqos   ;
    logic [3:0]        arregion;
    logic [USER_W-1:0] aruser  ;
    logic              arvalid ;
    logic              arready ;

    // -- Read Data (R): lo slave manda i dati letti ---------------------------
    logic [ID_W-1:0]   rid     ;
    logic [DATA_W-1:0] rdata   ;
    logic [1:0]        rresp   ;
    logic              rlast   ;
    logic [USER_W-1:0] ruser   ;
    logic              rvalid  ;
    logic              rready  ;

    //-----------------------------------------------------------------------
    // ASSERZIONI DI PROTOCOLLO
    //-----------------------------------------------------------------------
    // Controlli fatti dal simulatore a ogni clock: se una regola AXI viene violata
    // stampano un errore. Disabilitabili a runtime con: AXI4_M0_IF.sva_en = 1'b0;
    //
    // Come si leggono:
    //   A |=> B       : se oggi vale A, al clock dopo deve valere B
    //   A |-> B       : se oggi vale A, oggi stesso deve valere B
    //   disable iff   : durante il reset (o con sva_en = 0) il controllo è spento
    //   $stable(x)    : x non è cambiato rispetto al clock precedente
    //   $isunknown(x) : x contiene bit X o Z
    bit sva_en = 1'b1;

    // VALID deve restare alto fino a READY
    property p_valid_stable(v, r);
        @(posedge aclk) disable iff (!aresetn || !sva_en) (v && !r) |=> v;
    endproperty

    // Il payload deve restare stabile mentre VALID=1 e READY=0
    property p_payload_stable(v, r, pl);
        @(posedge aclk) disable iff (!aresetn || !sva_en) (v && !r) |=> $stable(pl);
    endproperty

    // Nessun valore X/Z sui segnali di controllo fuori dal reset
    property p_no_x(sig);
        @(posedge aclk) disable iff (!aresetn || !sva_en) !$isunknown(sig);
    endproperty

    // Nessun valore X/Z sul payload quando VALID=1
    property p_no_x_valid(v, pl);
        @(posedge aclk) disable iff (!aresetn || !sva_en) v |-> !$isunknown(pl);
    endproperty

    // VALID basso durante il reset
    property p_reset_valid_low(v);
        @(posedge aclk) (!aresetn && sva_en) |-> (v !== 1'b1);
    endproperty

    // WRAP: lunghezza 2, 4, 8 o 16 beat (cioè len = 1, 3, 7, 15)
    property p_wrap_len(v, r, burst, len);
        @(posedge aclk) disable iff (!aresetn || !sva_en) (v && r && burst == 2'b10) |-> (len inside {1, 3, 7, 15});
    endproperty

    // -- VALID resta alto fino a READY ----------------------------------------
    A_AW_VALID_STABLE  : assert property (p_valid_stable(awvalid, awready))  else $error("[AXI4_M0_IF] AWVALID abbassato prima di AWREADY");
    A_W_VALID_STABLE   : assert property (p_valid_stable(wvalid , wready ))  else $error("[AXI4_M0_IF] WVALID abbassato prima di WREADY");
    A_B_VALID_STABLE   : assert property (p_valid_stable(bvalid , bready ))  else $error("[AXI4_M0_IF] BVALID abbassato prima di BREADY");
    A_AR_VALID_STABLE  : assert property (p_valid_stable(arvalid, arready))  else $error("[AXI4_M0_IF] ARVALID abbassato prima di ARREADY");
    A_R_VALID_STABLE   : assert property (p_valid_stable(rvalid , rready ))  else $error("[AXI4_M0_IF] RVALID abbassato prima di RREADY");

    // -- Il payload resta stabile mentre si aspetta READY ---------------------
    A_AW_STABLE : assert property (p_payload_stable(awvalid, awready, {awid, awaddr, awlen, awsize, awburst, awlock, awcache, awprot, awqos, awregion, awuser}))
                  else $error("[AXI4_M0_IF] Canale AW non stabile durante l'attesa di AWREADY");
    A_W_STABLE  : assert property (p_payload_stable(wvalid , wready , {wdata, wstrb, wlast, wuser}))
                  else $error("[AXI4_M0_IF] Canale W non stabile durante l'attesa di WREADY");
    A_B_STABLE  : assert property (p_payload_stable(bvalid , bready , {bid, bresp, buser}))
                  else $error("[AXI4_M0_IF] Canale B non stabile durante l'attesa di BREADY");
    A_AR_STABLE : assert property (p_payload_stable(arvalid, arready, {arid, araddr, arlen, arsize, arburst, arlock, arcache, arprot, arqos, arregion, aruser}))
                  else $error("[AXI4_M0_IF] Canale AR non stabile durante l'attesa di ARREADY");
    A_R_STABLE  : assert property (p_payload_stable(rvalid , rready , {rid, rdata, rresp, rlast, ruser}))
                  else $error("[AXI4_M0_IF] Canale R non stabile durante l'attesa di RREADY");

    // -- Niente X/Z -----------------------------------------------------------
    A_NO_X_CTRL : assert property (p_no_x({awvalid, awready, wvalid, wready, bvalid, bready, arvalid, arready, rvalid, rready}))
                  else $error("[AXI4_M0_IF] Valore X/Z su un segnale VALID/READY");
    A_NO_X_AW   : assert property (p_no_x_valid(awvalid, {awid, awaddr, awlen, awsize, awburst})) else $error("[AXI4_M0_IF] X/Z sul canale AW");
    A_NO_X_W    : assert property (p_no_x_valid(wvalid , {wstrb, wlast}))                        else $error("[AXI4_M0_IF] X/Z sul canale W");
    A_NO_X_B    : assert property (p_no_x_valid(bvalid , {bid, bresp}))                          else $error("[AXI4_M0_IF] X/Z sul canale B");
    A_NO_X_AR   : assert property (p_no_x_valid(arvalid, {arid, araddr, arlen, arsize, arburst})) else $error("[AXI4_M0_IF] X/Z sul canale AR");
    A_NO_X_R    : assert property (p_no_x_valid(rvalid , {rid, rresp, rlast}))                   else $error("[AXI4_M0_IF] X/Z sul canale R");

    // -- VALID basso durante il reset -----------------------------------------
    A_RST_AWVALID : assert property (p_reset_valid_low(awvalid)) else $error("[AXI4_M0_IF] AWVALID alto durante il reset");
    A_RST_WVALID  : assert property (p_reset_valid_low(wvalid )) else $error("[AXI4_M0_IF] WVALID alto durante il reset");
    A_RST_ARVALID : assert property (p_reset_valid_low(arvalid)) else $error("[AXI4_M0_IF] ARVALID alto durante il reset");
    A_RST_BVALID  : assert property (p_reset_valid_low(bvalid )) else $error("[AXI4_M0_IF] BVALID alto durante il reset");
    A_RST_RVALID  : assert property (p_reset_valid_low(rvalid )) else $error("[AXI4_M0_IF] RVALID alto durante il reset");

    // -- Lunghezza valida per i burst WRAP ------------------------------------
    A_AW_WRAP_LEN : assert property (p_wrap_len(awvalid, awready, awburst, awlen)) else $error("[AXI4_M0_IF] AWLEN non valido per burst WRAP");
    A_AR_WRAP_LEN : assert property (p_wrap_len(arvalid, arready, arburst, arlen)) else $error("[AXI4_M0_IF] ARLEN non valido per burst WRAP");

    //-----------------------------------------------------------------------
    // CONTROLLO WLAST / RLAST
    //-----------------------------------------------------------------------
    // WLAST e RLAST devono essere a 1 solo sull'ultimo beat del burst.
    // Si ricorda la lunghezza (AWLEN/ARLEN) di ogni burst e si contano i beat.
    int unsigned sva_awlen_q[$];       // AWLEN dei burst di write in corso (in ordine)
    int unsigned sva_wbeat;            // Beat già visti del burst di write corrente
    int unsigned sva_arlen_q[int][$];  // ARLEN dei burst di read in corso, per ID
    int unsigned sva_rbeat[int];       // Beat già visti del burst di read corrente, per ID

    always @(posedge aclk) begin
        if (!aresetn) begin
            // In reset azzero tutto
            sva_awlen_q.delete();
            sva_arlen_q.delete();
            sva_rbeat.delete();
            sva_wbeat = 0;
        end
        else if (sva_en) begin

            // Ricordo la lunghezza di ogni burst di write accettato
            if (awvalid === 1'b1 && awready === 1'b1) begin
                sva_awlen_q.push_back(awlen);
            end

            // Per ogni beat W: WLAST deve essere a 1 solo sull'ultimo
            if (wvalid === 1'b1 && wready === 1'b1) begin
                if (sva_awlen_q.size() > 0 && (wlast === 1'b1) != (sva_wbeat == sva_awlen_q[0])) begin
                    $error("[AXI4_M0_IF] WLAST non coerente: beat %0d, AWLEN %0d", sva_wbeat, sva_awlen_q[0]);
                end

                if (wlast === 1'b1) begin
                    sva_wbeat = 0;
                    if (sva_awlen_q.size() > 0) begin
                        void'(sva_awlen_q.pop_front());
                    end
                end
                else begin
                    sva_wbeat++;
                end
            end

            // Ricordo la lunghezza di ogni burst di read accettato (per ID)
            if (arvalid === 1'b1 && arready === 1'b1) begin
                sva_arlen_q[int'(arid)].push_back(arlen);
                if (!sva_rbeat.exists(int'(arid))) begin
                    sva_rbeat[int'(arid)] = 0;
                end
            end

            // Per ogni beat R: RLAST deve essere a 1 solo sull'ultimo
            if (rvalid === 1'b1 && rready === 1'b1) begin
                if (sva_arlen_q.exists(int'(rid)) && sva_arlen_q[int'(rid)].size() > 0) begin
                    if ((rlast === 1'b1) != (sva_rbeat[int'(rid)] == sva_arlen_q[int'(rid)][0])) begin
                        $error("[AXI4_M0_IF] RLAST non coerente per RID %0h", rid);
                    end

                    if (rlast === 1'b1) begin
                        sva_rbeat[int'(rid)] = 0;
                        void'(sva_arlen_q[int'(rid)].pop_front());
                    end
                    else begin
                        sva_rbeat[int'(rid)]++;
                    end
                end
            end
        end
    end

endinterface : AXI4_M0_if
