function [med,qr,shift] = rrHRV(RR,num,type,overlap,grade,tolerance)
%rrHRV HRV based on relative RR intervals.
%   [med,qr,shift] = rrHRV(RR,num) computes the euclidean distance to the
%   center point of the return map of relative RR intervals of grade 1.
%   RR is a vector containing RR intervals in seconds.
%   num specifies the number of successive values for which the local
%   average heart rate will be computed.
%   med and qr are vectors of the same length as RR which is median (HRV)
%   and the interquartile range (annular intensity) of the euclidean
%   distance. 
%   shift is a matrix with the coordinates of the center point.
%   If num equals 0, the global measures will be computed.
%   For faster computation on local measures you can specify an overlap.
%   This is a value between 0 and 1. (default: 1)
%
%   [med,qr,shift] = rrHRV(RR,num,type), to specify the type of distance
%   measure (experimental usage). (default: 'central')
%   'central': The center point is computed from coordinates between -20
%   and +20 percent.
%   'central_shiftfilter': The center point is moving average filtered of
%   all coordinates in shift. Distances will be renewed.
%   'point2point': Without the use of a center point. Uses the length of
%   connected coordinates of the return map (The euclidean distance of
%   (rr(i),rr(i+1)) with (rr(i+1),rr(i+2))).
%
%   Example: If RR = repmat([1 .98 .9],1,3),
%      then HRV.rrHRV(RR) is 10.846 and [med,qr,shift] = HRV.rrHRV(RR)
%      results in med = 10.846 and qr = 6.8389 and 
%      shift = [-0.2899 -1.2171].

    if nargin<2 || isempty(num)
        num = 0;
    end
    if nargin<3 || isempty(type)
        type = 'central';
    end
    if nargin<4 || isempty(overlap)
        overlap = 1;
    end
    if nargin<5 || isempty(grade)
        grade = 1;
    end
    if nargin<6 || isempty(tolerance)
        tolerance = 20;
    end    

    rr_pct = rrx(RR,grade)*100;
    valid = abs(rr_pct)<tolerance;
    valid = valid(1:end-1) & valid(2:end);
    
    rr_med  = @(rr,z,valid) nanmedian(sqrt(sum([rr([valid; false])-z(1) rr([false; valid])-z(2)].^2,2)));
    rr_iqr  = @(rr,z,valid) diff(nanquantile(sqrt(sum([rr([valid; false])-z(1) rr([false; valid])-z(2)].^2,2)),[.25 .75]));
   
    if num>0
        med = NaN(size(rr_pct));
        qr = NaN(size(rr_pct));
        shift = NaN(length(rr_pct),2);        
    end
    
    if overlap==1
        steps = 1; 
    else
        steps = ceil(num*(1-overlap));
    end
    
    switch type
        case 'central'
            % euclidean measure to the center point
            if num==0
                z = [mean(rr_pct([valid; false])) mean(rr_pct([false; valid]))];
                shift = z;
                med = rr_med(rr_pct,z,valid);
                qr = rr_iqr(rr_pct,z,valid); 
            else
                for i=max(3,steps):steps:length(rr_pct)
                    rr_pct_part = rr_pct(max(i-num+1,1):i);
                    valid_part = valid(max(i-num+1,1):(i-1));
                    if sum(valid_part)>4
                        z = [mean(rr_pct_part([valid_part; false])) mean(rr_pct_part([false; valid_part]))];
                        shift(i,:) = z;
                        med(i) = rr_med(rr_pct_part,z,valid_part);
                        qr(i) = rr_iqr(rr_pct_part,z,valid_part);
                    end
                end 
            end  
            
        case 'central_shiftfilter'
            % euclidean measure to the filtered center point
            if num==0
                z = [mean(rr_pct([valid; false])) mean(rr_pct([false; valid]))];
                shift = z;
                med = rr_med(rr_pct,z,valid);
                qr = rr_iqr(rr_pct,z,valid); 
            else
                for i=3:length(rr_pct)
                    rr_pct_part = rr_pct(max(i-num+1,1):i);
                    valid_part = valid(max(i-num+1,1):(i-1));
                    if sum(valid_part)>4
                        z = [mean(rr_pct_part([valid_part; false])) mean(rr_pct_part([false; valid_part]))];
                        shift(i,:) = z;
                    end
                end
                shift = filter(ones(9,1)/9,1,shift);
                for i=max(3,steps):steps:length(rr_pct)
                    rr_pct_part = rr_pct(max(i-num+1,1):i);
                    valid_part = valid(max(i-num+1,1):(i-1));
                    med(i) = rr_med(rr_pct_part,shift(i,:),valid_part);
                    qr(i) = rr_iqr(rr_pct_part,shift(i,:),valid_part); 
                end             
            end
            
        case 'point2point'
            % euclidean distance of successive points 
            p2p = [NaN; sqrt(filter(ones(2,1),1,diff(rr_pct).^2))];
            if num==0
                quant = nanquantile(p2p',[.25 .5 .75]);
                med = quant(2);
                qr = quant(3)-quant(1);
            else              
                ts = NaN(length(rr_pct),num);
                for j=1:num
                    ts(j:end,j) = p2p(1:(end-j+1));
                end
                quant = nanquantile(ts,[.25 .5 .75]);
                med = quant(:,2);
                qr = quant(:,3)-quant(:,1);
            end
            
%         case 'allpoints'
%             % distance of all points to eachother           
%             p2p = NaN(length(rr_pct),num-1);
%             for j=1:num-1            
%                 p2p(:,j) = [NaN(j,1); sqrt(filter(ones(2,1),1,(rr_pct(j+1:end)-rr_pct(1:end-j)).^2))];
%                 p2p(j+1,j) = NaN;
%             end
%             
%             ts = NaN(length(rr_pct),nchoosek(num,2));
%             tmp = 1;
%             for j=1:num
%                 ts(:,tmp:tmp+num-j-1) = p2p(:,1:(end-j+1));
%                 tmp = tmp+num-j;
%             end
%             quant = nanquantile(ts,[.25 .5 .75]);
%             med = quant(:,2);
%             qr = quant(:,3)-quant(:,1);
                     
        otherwise
            warning('HRV.m: Unknown rrHRV type.')
    end
   
end


function [SD1,SD2,SD1SD2ratio] = returnmap_val(RR,num,flag,overlap)
%returnmap_val Results of the Poincare plot.
%   [SD1,SD2,SD1SD2ratio] = returnmap_val(RR,num) computes standard
%   deviations along the identity line and its perpendicular axis of the
%   return map of RR intervals, also known as Poincare map. This is done by
%   rotation of the coordinates. 
%   RR is a vector containing RR intervals in seconds.
%   num specifies the number of successive values for which the standard
%   deviations will be computed.  
%   If num equals 0, the global standard deviations will be computed.
%   SD1, SD2 and SD1SD2ratio are then numbers. Otherwise vectors of the
%   same length as RR.
%   For faster computation on local measures you can specify an overlap.
%   This is a value between 0 and 1. (default: 1)
%
%   [SD1,SD2,SD1SD2ratio] = returnmap_val(RR,num,flag), where flag is 0 or
%   1 to specify normalization by n-1 or n. (default: 1)
%
%   Example: If RR = repmat([1 .98 .9],1,3),
%      then [~,~,SD1SD2ratio] = HRV.returnmap_val(RR,6) results in
%      SD1SD2ratio = [NaN;NaN;0.6;1.7321;1.4354;1.4195;1.732;1.732;1.732].

    RR = RR(:);
    if nargin<2 || isempty(num)
        num = 0;
    end    
    if nargin<3 || isempty(flag)
        flag = 1; %The flag is 0 or 1 to specify normalization by n-1 or n.
    end
    if nargin<4 || isempty(overlap)
        overlap = 1;
    end
    
    X = [RR(1:end-1) RR(2:end)]';
    alpha = -45*pi/180;
    R = [cos(alpha) -sin(alpha); sin(alpha) cos(alpha)];
    XR = R*X;
    
    if num==0
        SD2 = HRV.nanstd(XR(1,:),flag,2);
        SD1 = HRV.nanstd(XR(2,:),flag,2);          
    else
        steps = ceil(num*(1-overlap));
        if steps>1
            j=1;
            ts1 = NaN(length(steps:steps:length(RR)-1),num);
            ts2 = ts1;            
            for i=steps:steps:length(RR)-1
                ts1(j,1:i-max(1,i-num+1)+1) = XR(1,max(1,i-num+1):i);
                ts2(j,1:i-max(1,i-num+1)+1) = XR(2,max(1,i-num+1):i);                
                j=j+1;
            end
            SD2_tmp = HRV.nanstd(ts1,flag,2);
            SD1_tmp = HRV.nanstd(ts2,flag,2); 
            
            SD2 = NaN(length(RR),1);
            SD1 = NaN(length(RR),1);
            SD2(steps+1:steps:length(RR)) = SD2_tmp;
            SD1(steps+1:steps:length(RR)) = SD1_tmp;
        else
            ts1 = NaN(length(RR),num);
            ts2 = NaN(length(RR),num);    
            for j=1:num
                ts1(j+1:end,j) = XR(1,1:end-j+1);
                ts2(j+1:end,j) = XR(2,1:end-j+1);        
            end
            SD2 = HRV.nanstd(ts1,flag,2);
            SD1 = HRV.nanstd(ts2,flag,2);
        end
    end
    SD1SD2ratio = SD1./SD2;
end

function hr = HR(RR,num) 
%HR Average heart rate.
%   hr = HR(RR,num) is the average heart rate of NN intervals.
%   RR is a vector containing RR intervals in seconds.
%   num specifies the number of successive values for which the local
%   average heart rate will be computed.
%   If num equals 0, the global haert rate will be computed.
%   hr is a column vector with the same length as RR.
%
%   Example: If RR = repmat([1 .9],1,5),
%      then HRV.HR(RR,7) is [60.0000;63.1579;62.0690;63.1579;62.5000;...
%      63.1579;62.6866;63.6364;62.6866;63.6364].
    
    RR = RR(:);
    if nargin<2 || isempty(num)
        num = 0;
    end   
    
    if num==0
        hr = 60*sum(double(~isnan(RR)))./HRV.nansum(RR); 
    else
        ts = NaN(length(RR),num);
        for j=1:num
            ts(j:end,j) = RR(1:end-j+1);
        end
        hr = 60*sum(double(~isnan(ts)),2)./HRV.nansum(ts,2); 
    end
end

function rr = rrx(RR,grade)
%rrx Relative RR intervals of grade x.
%   rr = rrx(RR) computes relative RR intervals of grade 1, which is the
%   the difference of consecutive RR intervals weighted by their mean. 
%   RR is a vector containing RR intervals in seconds.
%   rr is a vector of the same length as RR. rr(1) is NaN due to the fact,
%   that a predessor for the first RR interval is missing.
%
%   rr = rrx(RR,grade), to specify the grade for comparing RR(i) with
%   RR(i-grade). (default: 1)
%
%   Example: If RR = repmat([1 .98 .9],1,3),
%      then rrx(RR) is [NaN;-0.0202;-0.0851;0.1053;-0.0202;-0.0851;...
%      0.1053;-0.0202;-0.0851] and rrx(RR,3) is
%      [NaN;NaN;NaN;0;0;0;0;0;0;0] 

    RR = RR(:);
    if nargin<2
        grade = 1;
    end
    rr = [NaN(grade,1); 2*(RR((1+grade):end)-RR(1:(end-grade)))./...
        (RR((1+grade):end)+RR(1:(end-grade)))];
end




function RR = RRfilter(RR,limit)
%RRfilter Artifact filtering from RR sequences.
%   RR = RRfilter(RR,limit) removes artifacts from RR sequences using
%   relative RR intervals. 
%   RR is a vector containing RR intervals in seconds.
%   limit is a number in percent which specifies the boundary of trusted
%   relative RR intervals. (default: 20)
%
%   Example: If RR = [1.0 .98 .9 .1 .4 1.0 .98 .9],
%      then HRV.RRfilter(RR) is [1.00;0.98;0.90;NaN;NaN;NaN;0.98;0.90].

    RR = RR(:);
    if nargin<2
        limit = 20;
    end
    
    RR(RR>4) = NaN; %RR interval more than 4 seconds
    rr_pct = 100*rrx(RR);

    % unreasonable beat differences
    RR(rr_pct>max([limit 50]) & [rr_pct(2:end)<-max([limit 50]); false]) = NaN; %one inrecognized beat
    rr_pct = 100*rrx(RR);

    for wbp_lim = [80:-10:limit]-rem(limit,10)
        wbp = find(abs(diff(rr_pct))>wbp_lim);    
        wbp = wbp(diff(wbp)==1);
        wbp = wbp(diff(wbp)==1);  
        RR(wbp+1) = NaN; RR(wbp+2) = NaN; %wrong beat positions
        rr_pct = 100*rrx(RR); 
    end

    postmp = find(isnan(RR(1:(end-2))));
    RR(postmp(abs(rr_pct(postmp+2))>15)+1) = NaN; %unreasonble differences after NaN-values
    rr_pct = 100*rrx(RR);

    postmp = find(abs(rr_pct)>max([limit 50]));
    RR(postmp-1) = NaN; RR(postmp) = NaN; %unreasonble rr_pct values

end


function p = pattern(RR,grades,num)
%pattern Recognition of patterns and regularities in data.

    hrv_grade = struct; j=1;
    p = zeros(10,length(grades));
    for i=grades
        hrv_grade.(['grade' num2str(i)])= HRV.rrHRV(RR,num,[],[],i);          
        for k=1:10
            p(k,j) = sum(hrv_grade.grade1./hrv_grade.(['grade' num2str(i)])>(1+k/10))/size(hrv_grade.grade1,1);
        end
        j=j+1;
    end
    
    figure
    for i=grades
        plot(1:length(RR),hrv_grade.grade1./hrv_grade.(['grade' num2str(i)]))
        hold on
    end
    legend(num2str(grades(:)))
end

function rrx_view(RR,grades,xl)

    rr = struct;
    figure
    j=1;
    n1 = ceil(sqrt(length(grades)));
    n2 = ceil(length(grades)/n1);
    for i=grades
        rr.(['grade' num2str(i)]) = rrx(RR,i);
        subplot(n2,n1,j)
        plot(rr.(['grade' num2str(i)])(xl),rr.(['grade' num2str(i)])(xl+1),'o-k')
        xlim([-.15 .15])
        ylim([-.15 .15])
        grid on
        title(['grade' num2str(i)])
        j=j+1;
    end
end




% The following functions are helper functions to be independent from
% matlab toolboxes 
function m = nanmin(x,y,varargin)
    if (nargin == 1) %one variable only
        xnan = isnan(x);
        x(xnan) = inf;
        m = min(x);
        m(all(xnan)) = NaN;
    elseif (nargin == 2) %two variables
        xnan = isnan(x); x(xnan) = inf;
        ynan = isnan(y); y(ynan) = inf;      
        m = min(x,y);
        m(xnan & ynan) = NaN;
    elseif (nargin >= 3)        
        dim = varargin{1};
        xnan = isnan(x); x(xnan) = inf;
        ynan = isnan(y); y(ynan) = inf;
        m = min(x, y, dim);
        if isempty(y) %one variable, dimension specified                  
            m(all(xnan,dim)) = nan;               
        else %two variables, dimension specified
            m(xnan & ynan) = nan;
        end
    end    
end


function m = nanmax(x,y,varargin)
    if (nargin == 1) %one variable only
        xnan = isnan(x);
        x(xnan) = inf;
        m = max(x);
        m(all(xnan)) = NaN;
    elseif (nargin == 2) %two variables
        xnan = isnan(x); x(xnan) = inf;
        ynan = isnan(y); y(ynan) = inf;      
        m = max(x,y);
        m(xnan & ynan) = NaN;
    elseif (nargin >= 3)        
        dim = varargin{1};
        xnan = isnan(x); x(xnan) = inf;
        ynan = isnan(y); y(ynan) = inf;
        m = max(x, y, dim);
        if isempty(y) %one variable, dimension specified                  
            m(all(xnan,dim)) = nan;               
        else %two variables, dimension specified
            m(xnan & ynan) = nan;
        end
    end    
end


function s = nansum(x, varargin)
    if (nargin < 2) % check input
        dim = find(size(x)>1, 1);
        if isempty(dim)
            dim=1;
        end
    else
        dim = varargin{1};
    end
    
    % replace nans with zeros and compute the sum
    x(isnan(x)) = 0;
    s = sum(x, dim);    
end


function med = nanmedian(x,varargin)
     if nargin < 2 % check input
         dim = find(size(x)>1, 1);
         if isempty(dim)
             dim=1;
         end
     else
         dim = varargin{:};
     end
 
     % determine number of regular (not nan) data points
     n = sum(not(isnan(x)), dim);
     if n==0 
         med = NaN;
     elseif isempty(n)
         med = [];
     else     
         % sort data (nans move to the end)
         x = sort(x, dim);

         % calculate median of regular data points only
         sx = size(x);
         step = prod(sx(1:dim-1)); %linear indexing step between consecutive points along dimension
         start = reshape((0:(prod(sx)/sx(dim)-1)), size(n));
         start = floor(start / prod(sx(1:dim-1))) * prod(sx(1:dim)) + ...
                    mod(start, prod(sx(1:dim-1))); %first point along dimension
         med = x(start + step*ceil(n./2-0.5)+1)/2 + x(start + step*floor(n./2-0.5)+1)/2;
     end
end


function x_quant = nanquantile(x,quantiles,varargin)
%nanquantile Computes empirical quantiles of each column or row of a matrix
%without any interpolation scheme.
%   x_quant = nanquantile(x,quantiles) computes quantiles of each column of
%   a matrix.
%   x is a matrix.
%   quantiles is a vector with probabilities.
%   dim specifies in which dimension the quantiles will be computed.
%   x_quant is a matrix containing desired quantiles.
%
%   Example: If x = [1 2 NaN; 3 4 5; 6 7 8] and quantiles=[.25 .50],
%      then nanquantile(x,quantiles) is [1.0 3.0 6.0; 1.5 4.0 7.0]
%      and nanquantile(x,quantiles,2) is [1.0 3.0; 2.0 4.0; 5.0 6.5].

    if (nargin < 3) % check input
        dim = find(size(x)==1, 1);
        if isempty(dim)
            dim=1;
        end
    else
        dim = varargin{1};
    end
    quantiles = quantiles(:);
    
    if isempty(x)
        x_quant = NaN(size(quantiles));
    else    
        if dim==1
            x = x';
        end

        x = sort(x,1);
        n = sum(~isnan(x),1);    
        q = repmat(quantiles,1,size(x,2)).*repmat(n,size(quantiles,1),1) + ...
            repmat((0:(size(x,2)-1))*size(x,1),size(quantiles,1),1);              

        q(q==0) = 1;
        x = x(:);

        x_quant1 = (x(ceil(q))+x(min(size(x,1),ceil(q)+1)))/2;
        x_quant = x(ceil(q));
        x_quant(floor(q)==ceil(q)) = x_quant1(floor(q)==ceil(q));
    end
    
    if dim>1
        x_quant = x_quant';
    end    
end


function m = nanmean(x, varargin)
    if (nargin < 2) % check input
        dim = find(size(x)>1,1);
        if isempty(dim)
            dim = 1;
        end
    else
        dim = varargin{1};
    end

    % determine number of regular (not nan) data points
    n = sum(not(isnan(x)),dim);

    % replace nans with zeros and compute mean value(s)
    x(isnan(x)) = 0;
    n(n==0) = nan;
    m = sum(x,dim)./n;
end


function s = nanstd(x, opt, varargin)
    if (nargin < 3) % check input
        dim = find(size(x)>1,1);
        if isempty(dim)
            dim = 1;
        end
    else
        dim = varargin{1};
    end
     
    if (nargin < 2) || isempty(opt)
        opt = 0;
    end
 
    % determine number of regular (not nan) data points and nans
    n = sum(not(isnan(x)),dim);
	nnan = sum(isnan(x),dim);
     
    % replace nans with zeros, remove mean value(s) and compute squared sums
    x(isnan(x)) = 0;
    m = sum(x, dim)./n;
    x = x-repmat(m, size(x)./size(m));
    s = sum(x.^2, dim);

    % remove contributions of added zeros
    s = s-(m.^2).*nnan;

    % normalization
    if (opt == 0)
        s = sqrt(s./max(n-1,1));
    elseif (opt == 1)
        s = sqrt(s./n);
    else
        error('HRV.nanstd: unkown normalization type');
    end
end


function [z,m,s] = nanzscore(x,opt,varargin)
    if (nargin < 3) % check input
        dim = find(size(x)>1,1);
        if isempty(dim)
            dim = 1;
        end
    else
        dim = varargin{1};
    end

    if (nargin < 2) || isempty(opt)
        opt = 0;
    end

    % compute mean value(s) and standard deviation(s)
    m = HRV.nanmean(x,dim);
    s = HRV.nanstd(x,opt,dim);    
    % computer z scores
    z = (x-repmat(m,size(x)./size(m)))./repmat(s,size(x)./size(s));
end



