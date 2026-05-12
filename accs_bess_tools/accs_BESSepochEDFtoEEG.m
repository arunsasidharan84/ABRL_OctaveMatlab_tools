function [EEG,binnames,binindx,binIDs] = accs_BESSepochEDFtoEEG(filepath)
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%% accs_BESSepochEDFtoEEG
%   - To import EDF files of BESS epochs into EEGLAB structure
% 
% Usage:
%   >> EEG = accs_BESSepochEDFtoEEG(filepath)
%
% Inputs:
%   filepath    = [string] path of the .edf file to be imported
%   [NOTE: Need the '*__BinInfo.txt' and '*_EpochTimeInfo.txt' in the same path]
% 
% Outputs:
%   EEG         = [structure] in EEGLAB format
%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% Original author: 12 MAR 2023; Arun Sasidharan, CCS, NIMHANS & ABRL
% 
% Copyright (C) 2023 ABRL, Axxonet System Technologies Pvt Ltd., Bengaluru, India
% 
% Permission is hereby granted, free of charge, to any person obtaining a 
% copy of this software and associated documentation files (the "Software"), 
% to deal in the Software without restriction, including without limitation 
% the rights to use, copy, modify, merge, publish, distribute, sublicense, 
% and/or sell copies of the Software, and to permit persons to whom the 
% Software is furnished to do so, subject to the following conditions:
% 
% The above copyright notice and this permission notice shall be included 
% in all copies or substantial portions of the Software.
% 
% THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS 
% OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY, 
% FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL 
% THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR 
% OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, 
% ARISING FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR 
% OTHER DEALINGS IN THE SOFTWARE.
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

%% Load edf as EEGLAB EEG structure
EEG         = accs_loadEDFtoEEG(filepath);
srate       = EEG.srate;      

%% Get bin name info for the epochs
fid         = fopen([filepath(1:end-4),'__BinInfo.txt'],'r');
bininfo     = textscan(fid, '%d%d%s%d%d', 100000,...
    'ReturnOnError', true,'HeaderLines',1,'Delimiter',',');
fclose(fid);
binnames    = bininfo{3};
binindx     = bininfo{5};
bintypes    = unique(binnames,'stable'); 
binIDs      = zeros(size(binnames)); 
for bin_no = 1:length(bintypes)
    binIDs(strcmp(binnames,bintypes(bin_no))) = bin_no;
end

%% Get epoch time info
fid         = fopen([filepath(1:end-4),'_EpochTimeInfo.txt'],'r');
epochinfo   = textscan(fid, '%d%s%f%s', 100000,...
    'ReturnOnError', true,'HeaderLines',1,'Delimiter','\t');
fclose(fid);
prestim     = epochinfo{3}(3);
poststim    = epochinfo{3}(4);
epoch_len   = round((prestim + poststim)*srate);
timepts     = -prestim:1/srate:poststim;
timepts     = timepts(1:epoch_len); 
zeroevt_indx    = find(strcmp({EEG.event.type},'0')); 
if isempty(zeroevt_indx)
    zeroevt_indx = find(strcmp({EEG.event.type},'#E0'));
end
zeroevt_lat     = [EEG.event(zeroevt_indx).latency];
timelockevt = zeroevt_lat(1);

%% Fold EEG data into epochs
eegdata         = double(EEG.data);
[nchans,npnts]  = size(eegdata);    
n_epochs        = floor(npnts/epoch_len);
eegdata         = eegdata(:,1:epoch_len*n_epochs);% Remove extra points at the end
epochdata       = reshape(eegdata,[nchans,epoch_len,n_epochs]);

%% Update to EEGLAB structure
EEG.data    = epochdata;
EEG.trials  = n_epochs;
EEG.times   = timepts*1000;
EEG.pnts    = epoch_len;
EEG.xmin    = timepts(1);
EEG.xmax    = timepts(end);

%% Update to event structure for ERPLAB
[EEG.event(:).epoch]        = deal(0);
[EEG.event(:).bepoch]       = deal(0);
[EEG.event(:).bini]         = deal(-1);
[EEG.event(:).binlabel]     = deal('""');
[EEG.event(:).codelabel]    = deal('""');
[EEG.event(:).enable]       = deal(1);
[EEG.event(:).flag]         = deal(0);
[EEG.event(:).item]         = deal(0);

% Add epoch level details to event structure
epoch_no = 1;
evt2remove     = false(1,length(EEG.event));
epochs2enable  = ones(1,n_epochs);   
for evt_no = 1:length(EEG.event)
    if isnan(str2double(EEG.event(evt_no).type))
        evt2remove(evt_no) = true;
        EEG.event(evt_no).type = '0';
    else
        EEG.event(evt_no).type = num2str(str2double(EEG.event(evt_no).type));
    end 
    
    if EEG.event(evt_no).latency >= zeroevt_lat(epoch_no)+epoch_len-timelockevt
        epoch_no = epoch_no + 1;
    end 
    EEG.event(evt_no).epoch     = epoch_no;
    EEG.event(evt_no).bepoch    = epoch_no;
    EEG.event(evt_no).item      = evt_no;               
    
    % Add bin details if it is a time lock event
    if any(evt_no == zeroevt_indx)
        evt_binID   = binIDs(binindx == epoch_no);
        if ~isempty(evt_binID)
            evt_binID   = sprintf('%i,',evt_binID);
            EEG.event(evt_no).type =...
                sprintf('B%s(%s)',evt_binID(1:end-1),EEG.event(evt_no).type);
            EEG.event(evt_no).binlabel = EEG.event(evt_no).type;
            EEG.event(evt_no).bini = str2num(evt_binID); %#ok<ST2NM>
        else
            epochs2enable(epoch_no) = -1;
            EEG.event(evt_no).type = sprintf('B%i(-99)',length(bintypes)+1);
            EEG.event(evt_no).binlabel = EEG.event(evt_no).type;
            EEG.event(evt_no).bini = length(bintypes)+1;
        end
    end
end

EEG.event = orderfields(EEG.event);

%% Update to epoch structure
EEG.epoch = struct();
for epoch_no = 1:n_epochs
    epochevt_indx   = find([EEG.event(:).epoch] == epoch_no);  
    zeroevt_latency = EEG.event(zeroevt_indx(epoch_no)).latency;
    [EEG.event(epochevt_indx).enable] = deal(epochs2enable(epoch_no));
    for epochevt_no = 1:length(epochevt_indx)
        indx = epochevt_indx(epochevt_no);

        EEG.epoch(epoch_no).event(epochevt_no)           = EEG.event(indx).item;
        EEG.epoch(epoch_no).eventbepoch{epochevt_no}     = EEG.event(indx).epoch;
        EEG.epoch(epoch_no).eventbini{epochevt_no}       = EEG.event(indx).bini;
        EEG.epoch(epoch_no).eventbinlabel{epochevt_no}   = EEG.event(indx).binlabel;
        EEG.epoch(epoch_no).eventcodelabel{epochevt_no}  = EEG.event(indx).codelabel;
        EEG.epoch(epoch_no).eventduration{epochevt_no}   = EEG.event(indx).duration;
        EEG.epoch(epoch_no).eventenable{epochevt_no}     = EEG.event(indx).enable;
        EEG.epoch(epoch_no).eventflag{epochevt_no}       = EEG.event(indx).flag;
        EEG.epoch(epoch_no).eventitem{epochevt_no}       = EEG.event(indx).item;
        EEG.epoch(epoch_no).eventlatency{epochevt_no}    = EEG.event(indx).latency - zeroevt_latency;
        EEG.epoch(epoch_no).eventtype{epochevt_no}       = EEG.event(indx).type;
        if EEG.event(indx).bini ~= -1
            EEG.epoch(epoch_no).eventbepoch{epochevt_no}     = EEG.event(indx).epoch;
        else
            EEG.epoch(epoch_no).eventbepoch{epochevt_no}     = 0;                
        end
    end
end

%% Create EVENTLIST for ERPLAB
EEG.EVENTLIST.setname       = EEG.setname;
EEG.EVENTLIST.report        = '';
EEG.EVENTLIST.bdfname       = '';
EEG.EVENTLIST.nbin          = length(bintypes)+1;
EEG.EVENTLIST.version       = '8.0.0';
EEG.EVENTLIST.account       = '';
EEG.EVENTLIST.username      = '';    
EEG.EVENTLIST.elname        = '';
EEG.EVENTLIST.eldate        = datestr(now());
EEG.EVENTLIST.eventinfo     = EEG.event;
    
ext_bintypes    = [bintypes;{'Rejected'}];
trialsperbin    = zeros(1,length(ext_bintypes));
for bin_no = 1:length(ext_bintypes)
    EEG.EVENTLIST.bdf(bin_no).description   = ext_bintypes{bin_no};
    EEG.EVENTLIST.bdf(bin_no).namebin       = sprintf('BIN%i',bin_no);
   
    trialsperbin(bin_no) = sum([EEG.event(:).bini] == bin_no);
end
EEG.EVENTLIST.trialsperbin  = trialsperbin;
    
%% Add reject structure
reject_list = {...
    {'rejjpE'        },...
    {'rejjp'         },...
    {'rejkurtE'      },...
    {'rejkurt'       },...
    {'rejmanualE'    },...
    {'rejmanual'     },...
    {'rejthreshE'    },...
    {'rejthresh'     },...
    {'rejconstE'     },...
    {'rejconst'      },...
    {'rejfreqE'      },...
    {'rejfreq'       },...
    {'icarejjpE'     },...
    {'icarejjp'      },...
    {'icarejkurtE'   },...
    {'icarejkurt'    },...
    {'icarejmanualE' },...
    {'icarejmanual'  },...
    {'icarejthreshE' },...
    {'icarejthresh'  },...
    {'icarejconstE'  },...
    {'icarejconst'   },...
    {'icarejfreqE'   },...
    {'icarejfreq'    },...
    {'rejglobal'     },...
    {'rejglobalE'    },...
    {'rejmanualcol'  },...
    {'rejthreshcol'  },...
    {'rejconstcol'   },...
    {'rejjpcol'      },...
    {'rejkurtcol'    },...
    {'rejfreqcol'    },...
    {'disprej'       },...
    {'threshold'     },...
    {'threshentropy' },...
    {'threshkurtact' },...
    {'threshkurtdist'},...
    {'gcompreject'   }};
for list_no = 1:length(reject_list)
    EEG.reject.(reject_list{list_no}{:}) = [];
end
