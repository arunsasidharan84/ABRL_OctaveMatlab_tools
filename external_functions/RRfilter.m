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
    
    %RR(RR>4) = NaN; %RR interval more than 4 seconds
    rr_pct = 100*HRV.rrx(RR);

    % unreasonable beat differences
    RR(rr_pct>max([limit 50]) & [rr_pct(2:end)<-max([limit 50]); false]) = NaN; %one inrecognized beat
    rr_pct = 100*HRV.rrx(RR);

    for wbp_lim = [80:-10:limit]-rem(limit,10)
        wbp = find(abs(diff(rr_pct))>wbp_lim);    
        wbp = wbp(diff(wbp)==1);
        wbp = wbp(diff(wbp)==1);  
        RR(wbp+1) = NaN; RR(wbp+2) = NaN; %wrong beat positions
        rr_pct = 100*HRV.rrx(RR); 
    end

    postmp = find(isnan(RR(1:(end-2))));
    RR(postmp(abs(rr_pct(postmp+2))>15)+1) = NaN; %unreasonble differences after NaN-values
    rr_pct = 100*HRV.rrx(RR);

    postmp = find(abs(rr_pct)>max([limit 50]));
    RR(postmp-1) = NaN; RR(postmp) = NaN; %unreasonble rr_pct values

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
%      then HRV.rrx(RR) is [NaN;-0.0202;-0.0851;0.1053;-0.0202;-0.0851;...
%      0.1053;-0.0202;-0.0851] and HRV.rrx(RR,3) is
%      [NaN;NaN;NaN;0;0;0;0;0;0;0] 

    RR = RR(:);
    if nargin<2
        grade = 1;
    end
    rr = [NaN(grade,1); 2*(RR((1+grade):end)-RR(1:(end-grade)))./...
        (RR((1+grade):end)+RR(1:(end-grade)))];
end
