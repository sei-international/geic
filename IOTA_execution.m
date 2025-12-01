% define parameters of model run

[~,physical_crop_commodity_list,...   - double; crop commmodity codes
   physical_cattle_commodity_list]... - double; cattle commodity codes
            = get_physical_commodity_list();

commodity_codes = [physical_crop_commodity_list,... % crop commmodity codes
    physical_cattle_commodity_list,... % cattle commmodity codes
    -2,... % coniferous timber
    -3]; % non-coniferous timber

years = 2005:2023; % row vector of chosen years

MRIO_name = '<insert_MRIO_name>'; % choice of MRIO
trade_data_name = '<insert_trade_data_type>'; % choice of trade data
save_folder_name = ['IOTA_' MRIO_name '_full_run_' trade_data_name '_' date];

tic
[T_impacts_dense,T_flags] = run_IOTA(years,commodity_codes,MRIO_name,trade_data_name,save_folder_name);
toc

disp('Run complete!')