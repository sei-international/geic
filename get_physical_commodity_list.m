function [physical_commodity_list,...                 - double; all commmodity codes
            physical_crop_commodity_list,...          - double; crop commmodity codes
            physical_cattle_commodity_list,...        - double; cattle commmodity codes
            physical_ctimber_commodity_list_prod,...  - double; produced coniferous timber commmodity codes
            physical_ctimber_commodity_list_trade,... - double; traded coniferous timber commmodity codes
            physical_ntimber_commodity_list_prod,...  - double; produced non-coniferous timber commmodity codes
            physical_ntimber_commodity_list_trade]... - double; traded non-coniferous timber commmodity codes
            = get_physical_commodity_list()

% 27-Jul-2023

    physical_crop_commodity_list = [
        15
        27
        44
        56
        71
        75
        79
        83
        89
        92
        94
        97
        101
        103
        108
        116
        122
        125
        135
        136
        137
        149
        156
        157
        161
        176
        181
        187
        191
        195
        197
        201
        203
        205
        210
        211
        216
        217
        220
        221
        222
        223
        224
        225
        226
        234
        236
        242
        249
        254
        260
        263
        265
        267
        270
        275
        277
        280
        289
        292
        296
        299
        305
        310
        328
        333
        336
        339
        358
        366
        367
        372
        373
        388
        393
        394
        397
        399
        401
        402
        403
        406
        407
        414
        417
        420
        423
        426
        430
        446
        449
        459
        461
        463
        486
        489
        490
        495
        497
        507
        512
        515
        521
        523
        526
        530
        531
        534
        536
        541
        542
        544
        547
        549
        550
        552
        554
        558
        560
        567
        568
        569
        571
        572
        574
        577
        587
        591
        592
        600
        603
        619
        656
        661
        667
        671
        677
        687
        689
        692
        693
        698
        702
        711
        720
        723
        748
        754
        771
        777
        780
        782
        788
        789
        800
        809
        813
        821
        826
        836]';

    % 'Cattle and buffalo meat (plus associated co-products)'. NB: the code
    % for combined cattle commodities is -1

    physical_cattle_commodity_list = [
        867
        868
        869
        919
        947
        948
        949
        957]';
    
    % Coniferous timber. NB: the code for combined coniferous timber commodities is -2
    physical_ctimber_commodity_list_prod = [
        1601    % Sawlogs and veneer logs, coniferous
        1602	% Pulpwood, round and split, coniferous (production)
        1623	% Other industrial roundwood, coniferous (production)
        ]';

    physical_ctimber_commodity_list_trade = 1651;    % Industrial roundwood, coniferous (export/import)
    
    % Non-coniferous timber. NB: the code for combined non-coniferous timber commodities is -3
    physical_ntimber_commodity_list_prod = [
        1604	% Sawlogs and veneer logs, non-coniferous
        1603	% Pulpwood, round and split, non-coniferous (production)
        1626	% Other industrial roundwood, non-coniferous (production)
        ]';

    physical_ntimber_commodity_list_trade = [
        1657    % Industrial roundwood, non-coniferous tropical (export/import)
        1670    % Industrial roundwood, non-coniferous non-tropical (export/import)
        ]';
    
    physical_commodity_list = [physical_crop_commodity_list,...
        physical_cattle_commodity_list,...
        physical_ctimber_commodity_list_prod,...
        physical_ctimber_commodity_list_trade...
        physical_ntimber_commodity_list_prod,...
        physical_ntimber_commodity_list_trade];

end