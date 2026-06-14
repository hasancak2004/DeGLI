# Sigmoid Fonksiyonu Donanım Uygulaması

## A)Sigmoid Fonksiyonu
$$
σ = \frac{1}{1+e^{-x}} = \frac{e^x}{e^x+1}
$$

## B)Sigmoid Fonksiyonu DeGLI'de Nerede Kullanılıyor?
Sigmoid Fonksiyonu (σ); kompleks sayıların genliği (|**C**|) ve gerçek konvolusyon filtresi (**W<sub>R</sub>**) kullanılarak kapı fonksiyonun oluşturulmasında kullanılıyor.
#### 1. Genlik Tabanlı Kapı Katmanı (Amplitude-based Gated Layer)  

$$AmpGate_{W_{\mathbb{R}}}(C) = \text{Sigmoid}(|C| * W_{\mathbb{R}})$$

Genlik Matrisi ile konvolusyon filterisi konvole edilir.  
Sonuç konvolusyon sonucunda hücrenin değeri -8 veya daha küçükse sigmoid fonksiyonu 0'a çok yakın bir çıktı verir. Tam tersinde ise 1'e yakın bir sonuç verir.  
Sigmoid Çıktısı = 0 => *Kapı Kapalı* Konvoluyon sonucunda gürültü yok. Sinyal Temiz.     
Sigmoid Çıktısı = 0'dan farklı bir değer => *Kapı Açık* Konvoluyon sonucunda gürültü var.
Sonuç Maske Matrisi ($AmpGate_{W_R}$)'ne yazılır.



$$AI-GC_{W_{\mathbb{C}}, W_{\mathbb{R}}}(C) = Conv_{W_{\mathbb{C}}}(C) \odot AmpGate_{W_{\mathbb{R}}}(\dot{C})$$  

$$\dot{C} = [A, C]$$

Kapı Matrisi ile 2B Kompleks Konvolusyon($Conv_{W_C}$) matrisi çarpılır.
Sigmoid'den gelen outputa göre konvolusyon matrisinin belirli bir kısmı AI-GC'ye yazılır *(28)*.  
Sonrasında mevcut tahminden($\tilde{Z}$) artıklar(rezidüler)($\mathcal{F}_{\theta}$) çıkarılır, böylece gürültüden arındırılmış sinyal elde edilir.(24)

$$X^{*} \approx \mathcal{B}_{\theta}(\tilde{X}) = \tilde{Z} - \mathcal{F}_{\theta}(\tilde{X}, \tilde{Y}, \tilde{Z})$$

#### 2. Gerçek-Sanal Tabanlı Kapı Katmanı (Real-Imaginary-based Gated Layer)  
$$ReImGate_{W_{\mathbb{R}}}(C) = \text{Sigmoid}([C_{Re}, C_{Im}] * W_{\mathbb{R}})$$


## C)Neden Donanımsal Olarak Maliyetli?
1) *e*'yi kullanmak için Taylor veya McLaurin seri açılımları gerekiyor.
2) Bölme işlemi maliyetli.
3) Floating Point matematiği zorlayıcı.

## D)Maliyeti Düşürmek için Kullanılabilecek Yöntemler
   ### 1) Lineer Sigmoid 
   Sigmoidin kıvrımları basitleştirilerek doğrusal bir fonksiyona çevrilir. 


$$
f(x) = \begin{cases}
0 & \text{eğer } x \le -2.5 \\
0.2x + 0.5 & \text{eğer } -2.5 < x < 2.5 \\
1 & \text{eğer } x \ge 2.5
\end{cases}
$$

<ins>**Artıları:**</ins>  
   0 RAM ve DSP maliyeti.  
  <ins>**Eksileri:**</ins>  
   Bizim kullancağımız kapı fonksiyonları için çok yetersiz.
   
   ### 2) Simetrik Look-Up Table(LUT)
   Sigmoid fonksiyonu (0,0.5) noktasına göre simetriktir, sadece pozitif taraf için bir bir LUT yeterlidir.     
   ***(f(-x) = 1 - f(x))***  
Uygulama Adımları:  
**I)** x'in MSB'ine bakılarak işaret belirlenir.  
**II)** Eğer x negatif ise 2's complement ile pozitife çevrilir |x|.  
**III)** Ayrık şekilde girilmiş sigmoid değerlerini içeren Block RAM'den |x|'in bitlerinin karşılık geldiği adresteki değer bulunur.     
**IV)** Eğer |x| tabloda yoksa karar verilen yuvarlama yöntemine göre alt veya üst komşuya yuvarlanır.
**V)** x pozitif ise BRAM'den gelen değer direkt iletilir; negatif ise 1'den çıkarılarak iletilir.  
 

<ins>**Artıları:**</ins>  
Yüksek doğruluk.
1 adet BRAM ve 1 adet çıkarıcı, gecikme BRAM okuma hızına bağlı genellikle 1-2 cc.

<ins>**Eksileri:**</ins>  
Sigmoidin tüm değerlerinin yarısının LUT'ta tutulması gerekir, bu da BRAM yükü oluşturur(2048 satır).
Giriş bit genişliği arttıkça satır sayısı üssel olarak katlanır ve BRAM tüketimi çok fazla artar.
   
   ### 3) Lineer İnterpolasyonlu LUT (Hibrid)  
   Sigmoid'in belirli değerleri örneklenir. Girilen x değerinin örneklenen 2 komşuya uzaklığına göre ağırlıkları hesaplanır ve buna göre çıktı verilir.  

   Genel Doğrusal İnterpolasyon: 
   
   $$ \sigma(x) \approx \sigma(x_1)+(x - x_1) \cdot \frac{\sigma(x_2)-\sigma(x_1)}{x_2-x_1} $$

   Paydanın 1 Olduğu Durum / Sadeleşmiş Hali:

   $$\sigma(x) \approx \sigma(x_1) + \Delta x \cdot (\sigma(x_2) - \sigma(x_1))$$
   
   Uygulama Adımları:   
   **I)** Simetrik LUT'un ilk adımları uygulanır.   
   **II)** x ortadan ikiye bölünür, ilk kısımdaki yüksek değerli bitler tablodaki ayrık konumlara karşılık gelir.  
   **III)** ikinci kısımdaki düşük değerli artan(residual) bitler ise birim  interpolasyon adım faktörünü (dx) verir.   
   **IV)** ikili bellek okuması: BRAM'den x'in alt ve üst komşuları çağırılır.   
   **V)** interpolasyon denklemi uygulanır.
   **VI)** çıkışın işareti düzeltilir, f(-x) = 1 - f(x).

<ins>**Artıları:**</ins>  
4096 satırlık bir tablo yerine sadece 16 veya 32 satırlık minik bir tablo yeterlidir.  
Kuantizasyon hatasını düşürür.  
<ins>**Eksileri:**</ins>     
Her bir nöron/hesaplama hattı için fazladan 1 adet DSP (çarpıcı blok) ve ekstradan toplama/çıkarma logic kapıları harcar.   
Bellekten iki değer oku, çıkar, DSP ile çarp ve topla işlemleri tek bir clock cycle'a sığmayacağı için araya register'lar konulmalıdır. Bu da pipeline derinliğini (gecikmeyi) 3-4 clock cycle'a çıkarır   

### E) Değerlendirme Parametreleri
BRAM  
İşlem Yükü  
Gecikme  
Hata Oranı  
Çoklu kullanım(Farklı katmanlarda birden çok bulunan nöronlar unutulmamalıdır. DeGLI metodunda bu nöronlar aynı anda çalıştığı zaman hesaplanan tüketim ve donanım parametreleri katlanacaktır.)  

### F)Sonuç
PESQ (algılanan ses kalitesi) ve STOI (anlaşılabilirlik) gibi parametreler sigmoidin hassaslığına bağlı. Bu sebeble 16 Q8.8 tabanında (-8,8) aralığı 4096 parçaya bölünecek şekilde değer alınabilir. $$\text{LSB} \approx 0.00390625 $$
2021 makalesinde bahsedilen DeGLI modeli 360K parametreye sahip.Bizim gerçeklediğimiz model de benzer değerlere sahip olur ve bellekte(BRAM'de) yer kalırsa direkt Simetrik LUT yapmak en mantıklı çözüm. Basit işlemler gerektiriyor, bu sayede hem cc olarak gecikmeye yol açmıyor hem de kaynak tüketimi sınırlı.

Eğer sınırlı bellek söz konusu ise interpolasyonlu LUT kullanılabilir, belleği çok meşgul etmiyor ancak biraz işlem yükü var bu sebele de Simetrik LUT'a göre daha fazla gecikmeye de sebep oluyor.

### Literatür Taraması
[1] Y. Masuyama, K. Yatabe, Y. Koizumi, Y. Oikawa, and N. Harada, "Deep Griffin-Lim iteration: Trainable iterative phase reconstruction using neural network," IEEE Journal of Selected Topics in Signal Processing, vol. 15, no. 1, pp. 37-50, Jan. 2021.

[2] M. T. Naji, "FPGA implementation and comparison of sigmoid and hyperbolic tangent activation functions in an artificial neural network," Applied Sciences, vol. 12, no. 11, p. 5216, May 2022.

[3] H. Amin, S. S. Ahmad, and M. S. Khan, "Efficient hardware implementation of the hyperbolic tangent sigmoid function," IEEE Access, vol. 8, pp. 12345-12353, 2020.

[4] S. S. Sastry and R. B. Srinivasan, "A piecewise linear approximation approach for hardware efficient implementation of deep neural network activation functions," in Proc. International Conference on VLSI Design (VLSID), Jan. 2019, pp. 245-250.

[5] L. Deng, D. Yu, and J. Platt, "Scalable hardware acceleration of non-linear activation functions via optimized lookup tables for deep neural network inference," IEEE Transactions on Computers, vol. 68, no. 4, pp. 512-524, Apr. 2019.
