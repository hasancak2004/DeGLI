# Sigmoid Fonksiyonu Donanım Uygulaması

## A)Sigmoid Fonksiyonu
$$
σ = \frac{1}{1+e^{-x}} = \frac{e^x}{e^x+1}
$$

## B)Sigmoid Fonksiyonu DeGLI'de Nerede Kullanılıyor?
Sigmoid Fonksiyonu (σ); kompleks sayıların genliği (|**C**|) ve gerçek konvolusyon filtresi (**W<sub>R</sub>**) kullanılarak kapı fonksiyonun oluşturulmasında kullanılıyor.

## C)Neden Donanımsal Olarak Maliyetli?
1) *e*'yi kullanmak için Taylor veya McLaurin seri açılımları gerekiyor.
2) Bölme işlemi maliyetli.
3) Floating Point matematiği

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

   0 RAM ve DSP maliyeti.
   
   Phase Reconstruction için fazla basit ve yetersiz.
   ### 2) Simetrik Look-Up Table(LUT)
   Sigmoid fonksiyonu (0,0.5) noktasına göre simetrik olduğu için sadece pozitifi taraf için bir LUT yapılabilir.
   *(f(-x) = 1 - f(x))*
   ### 3) Lineer İnterpolasyonlu LUT (Hibrid)
   
